class_name HordeShop
extends Node3D
## Everything one spends points on in the zombie mode (1.30.0): boarded-up ways, guns on the walls, the weapon crate, the workbench
## that makes a gun better and the drink machines; and the presents the dead drop now and then. The server sells, every screen
## builds the same things from HordePlan and the baked floor. A child of Horde.

const ROLL := 3.3 # s the crate takes to choose...
const WAITS := 9.0 # ...and how long the gun waits to be taken
const FORGE_WORK := 5.0 # s the forge works on a gun...
const FORGE_WAIT := 15.0 # ...and how long it holds it out before it takes it back for good
## The forge (Tripo model, measured on its front and with rays, 1.31.0): the top of the tray in its chamber the gun stands on, where
## the gun floats when it comes out, its name plate [middle, how wide and high], the two glass orbs on its coils. Its hammer is the node
## "Press" (fit_thing.py part=): it rises a little and slams down FORGE_SLAM.
const FORGE_SLOT := Vector3(0.07, 0.60, 0.02)
const FORGE_FRONT := Vector3(0.07, 0.86, -0.66)
const FORGE_SLAM := 0.035
const FORGE_PLATE := [Vector3(0.05, 1.24, -0.16), Vector2(0.48, 0.11)]
const FORGE_ORBS := [Vector3(0.72, 1.565, -0.16), Vector3(-0.58, 1.545, -0.14)]
const FORGE_HITS := [2.0, 2.39, 2.97] # s into its work: the hammer comes down (where forge_in has its three blows)
const REACH := 1.95
const BOON := 25.0 # s a present works (1.35.1: BOON_CLASSIC in Classic)
const LIES := 26.5 # s it lies there (1.35.1: was 26)
const CHANCE := 0.035 # that one of them drops something (1.35.1: CHANCE_CLASSIC in Classic)
const BOON_CLASSIC := 30.0
const CHANCE_CLASSIC := 0.025
const MOST_DROPS := 4 # in one wave

enum {DOOR, GUN, BOX, BENCH, DRINK}
enum Gift {AMMO, SKULL, MONEY, NUKE, KIT, SALE, BOARDS, TIP} # (1.33.0: the last three on the maps made for Zombies)
const GIFTS := [["Full ammo", "ammo", "vo_zz_ammo", 0.78], ["One shot kills", "skull", "vo_zz_kill", 1.15], ["Double points", "money", "vo_zz_points", 1.1], ["Boom", "bomb", "vo_zz_nuke", 1.1], ["All well again", "kit", "vo_zz_fix", 1.1],
	["Clearance sale", "sale", "vo_zz_sale", 1.1], ["Boarded up", "boards", "vo_zz_boards", 1.1], ["Tip jar", "tip", "vo_zz_tip", 1.1]]
const SALE := 30.0 # s the crate costs next to nothing (Clearance sale)...
const SALE_PRICE := 10 # ...this
const ROLLS := Vector2i(5, 9) # (1.33.0) the crate moves on after so many rolls, on the maps that give it other spots
const TWICE := 2500 # a second forging: the gun's rounds shock
const WONDER_ODDS := 0.09 # (1.33.0) the crate's chance of the map's wonder weapon
const SONG_WAIT := Vector2(30.0, 75.0) # s between two songs of the drink machines...
const SONG_NEAR := 13.0 # ...and somebody has to be this near to one
const WOODS := [Color(0.56, 0.42, 0.27), Color(0.46, 0.34, 0.22), Color(0.62, 0.50, 0.35)]

var _box_turn := -1 # (the --box test hook's turn)
var horde: Horde
var open := 0 # synced, bits: the ways that are free
var insta := 0 # synced: s one shot is enough
var twice := 0 # synced: s points count double
var box := PackedInt32Array() # synced: the crate is open: [whose it is, which gun (-2: the Chair, it moves on), better, may be taken]
var box_paid := 0 # (server) what the roll cost
var forge := PackedInt32Array() # synced: the forge has somebody's gun: [whose, which gun, 1 = it is out and may be taken]
var juice := 0 # synced: how often the Buddy Juice got up who plays alone
var power := 1 # synced (1.32.0): 0 = the drink machines and the forge have no power yet; the breaker is on the forge
var sale := 0 # synced (1.33.0): s the Clearance sale still runs

# server
var _insta_t := 0.0
var _twice_t := 0.0
var _box_t := 0.0
var _forge_t := 0.0
var _gifts := {} # id -> [kind, place, s left]
var _gift_ids := 0
var _made := 0 # in this wave
var _song_t := 20.0
var _song_last := -1
var _link_made := 0
var _sale_t := 0.0
var _rolls := 7 # (1.33.0) rolls left before the crate moves on
var _thirds := {} # (1.33.0) peer -> [gun, rounds in it, in the pockets, better]: the gun Third Hand Tonic lets them carry
var _twice := {} # (1.33.0) peer -> bits: the guns forged a second time
var _crate_at := -1 # (every screen) the crate spot shown
var _beams: Array = [] # (every screen) the light over the crate, or over every spot while the sale is on
var _joke: Node3D
# every screen
var _built_for: Node = null
var _doors: Array = [] # one for each way: {"body", "look", "planks"} ({} = open)
var _links: Array = []
var _things: Array = [] # [[what, place, yaw]] as baked
var _nodes: Array = [] # their nodes
var _flying: Array = [] # planks on their way: [node, velocity, spin, s]
var _shown := {} # gift id -> [node, kind, place, s]
var _lid: Node3D
var _lid_angle := 0.0
var _box_guns: Array = []
var _box_t_here := 0.0
var _box_light: OmniLight3D
var _forge: Node3D # the forge (every screen)
var _forge_gun: Node3D # the gun going in or coming out
var _forge_shown := PackedInt32Array() # what the forge was doing a frame ago
var _forge_here := 0.0 # s since then
var _forge_light: OmniLight3D
var _forge_hum: AudioStreamPlayer3D
var _forge_body: Node3D # its model (it jumps when the hammer comes down)
var _forge_press: Node3D # its hammer
var _press_y := 0.0 # ...where it rests
var _forge_lift := 0.0 # half the height of the gun in it
var _forge_orbs: Array = [] # [glow material, lamp]
var _breaker: Node3D # (1.32.0) the breaker box on the forge's side, every screen...
var _lever: Node3D # ...its lever: down while there is no power
var _breaker_lamp: StandardMaterial3D
var _t := 0.0
var _looked := false
var _song: AudioStreamPlayer3D # the machine that sings
var _song_at := -1 # which of the things it is
var _lights: Array = [] # what glows on the machines: [its materials, their strength, which drink, lamp, its strength, its MachineFx]
var _fx := {} # thing -> its MachineFx (the drink machines and the forge)
var _forge_fx: MachineFx


func _plan() -> Array:
	return HordePlan.doors(horde.fight.game.map_id)


## The Buddy Juice runs out for who plays alone.
func empty(which: int) -> bool:
	return which == Perks.FRIEND and juice >= PH.PERK_FRIEND_ALONE and horde._folks().size() == 1


func is_open(i: int) -> bool:
	return open & (1 << i) != 0


# ------------------------------------------------------------------ server

func begin() -> void:
	open = int(Net.args.get("doors", (1 << _plan().size()) - 1 if bool(horde.fight.game.rule("doors")) else 0)) # test hook: --doors=255 starts with the ways free
	insta = 0
	twice = 0
	_insta_t = 0.0
	_twice_t = 0.0
	box = PackedInt32Array()
	forge = PackedInt32Array()
	power = int(horde._began > 1 or Net.args.has("doors") or Net.args.has("power") or bool(horde.fight.game.rule("power"))) # (a game from wave 1 begins in the dark; tests from further on with it; 1.33.0: a rule)
	sale = 0
	_sale_t = 0.0
	_rolls = randi_range(ROLLS.x, ROLLS.y)
	_thirds.clear()
	_twice.clear()
	_gifts.clear()
	_made = 0
	juice = 0
	_song_t = SONG_WAIT.x * 0.5
	_build()


func stop() -> void:
	open = 0
	insta = 0
	twice = 0
	box = PackedInt32Array()
	forge = PackedInt32Array()
	power = 1
	sale = 0
	_gifts.clear()
	_clear()


func wave_begins() -> void:
	_made = 0


func tick(delta: float) -> void:
	if horde.rest > 0: # (1.32.0) the presents' clocks stop between waves: nothing to shoot then
		delta = 0.0
	if _insta_t > 0.0 or insta > 0:
		_insta_t = maxf(_insta_t - delta, 0.0)
		insta = ceili(_insta_t)
	if _twice_t > 0.0 or twice > 0:
		_twice_t = maxf(_twice_t - delta, 0.0)
		twice = ceili(_twice_t)
	if _sale_t > 0.0 or sale > 0:
		_sale_t = maxf(_sale_t - delta, 0.0)
		sale = ceili(_sale_t)
	if not box.is_empty():
		_box_t += delta
		if box[3] == 0 and _box_t >= ROLL and box[1] < 0: # (1.33.0) the Chair: the crate flies off to another spot
			_crate_leaves()
		elif box[3] == 0 and _box_t >= ROLL:
			box = PackedInt32Array([box[0], box[1], box[2], 1])
		elif _box_t >= ROLL + WAITS or horde.fight.game.get_player(box[0]) == null:
			box = PackedInt32Array()
	if not forge.is_empty():
		_forge_t += delta
		var who: Node = horde.fight.game.get_player(forge[0])
		if who != null and who.down and forge[2] == 1: # (it waits for somebody who is down)
			_forge_t = minf(_forge_t, FORGE_WORK + 2.0)
		if who == null:
			forge = PackedInt32Array()
		elif forge[2] == 0 and _forge_t >= FORGE_WORK:
			forge = PackedInt32Array([forge[0], forge[1], 1])
		elif _forge_t >= FORGE_WORK + FORGE_WAIT:
			print("[PH] horde: the forge takes the %s back from %s" % [Arsenal.forged_name(forge[1]), who.display_name])
			horde.fight.game._feed.rpc("The forge took %s's %s back" % [who.display_name, Arsenal.forged_name(forge[1])])
			forge = PackedInt32Array()
	_song_t -= delta if power == 1 else 0.0 # (no songs without power)
	if _song_t <= 0.0:
		_song_t = 4.0
		_sing()
	for id: int in _gifts.keys():
		var g: Array = _gifts[id]
		g[2] = float(g[2]) - delta
		if float(g[2]) <= 0.0:
			_gifts.erase(id)
			_took.rpc(id, 0)
			continue
		for p in horde.standing():
			var d: Vector3 = p.global_position - (g[1] as Vector3)
			if Vector2(d.x, d.z).length() < 1.25 and absf(d.y) < 1.7:
				_gifts.erase(id)
				_took.rpc(id, p.peer_id)
				_unwrap(g[0], p)
				break


## Now and then one of the machines sings to whoever stands near.
func _sing() -> void:
	var may: Array = []
	for i in _things.size():
		if int(_things[i][0]) < HordePlan.DRINK or i == _song_last or empty(int(_things[i][0]) - HordePlan.DRINK):
			continue
		for p in horde._folks():
			var off: Vector3 = p.global_position - (_things[i][1] as Vector3)
			if p.alive and off.length() < SONG_NEAR and absf(off.y) < 2.0:
				may.append(i)
				break
	if may.is_empty():
		return
	_song_last = may[randi() % may.size()]
	_song_t = 27.0 + randf_range(SONG_WAIT.x, SONG_WAIT.y)
	_jingle.rpc(_song_last)


@rpc("authority", "call_local", "reliable")
func _jingle(i: int) -> void:
	if Fx.off() or i < 0 or i >= _things.size():
		return
	_hush(0.3)
	_song = AudioStreamPlayer3D.new()
	_song.stream = Sfx.stream("jingle_" + Perks.key(clampi(int(_things[i][0]) - HordePlan.DRINK, 0, Perks.COUNT - 1)))
	_song.bus = Sfx.bus("Effects")
	_song.volume_db = -3.0
	_song.unit_size = 4.0
	_song.max_distance = 34.0
	_song.attenuation_filter_cutoff_hz = 9000.0 # (from a little loudspeaker)
	_song.position = (_things[i][1] as Vector3) + Vector3.UP * 1.5
	add_child(_song)
	_song.play()
	_song.finished.connect(_hush.bind(0.01))
	_song_at = i


## The song ends (within `time` s).
func _hush(time: float) -> void:
	if _song == null or not is_instance_valid(_song):
		_song = null
		_song_at = -1
		return
	var old := _song
	_song = null
	_song_at = -1
	var tw := old.create_tween()
	tw.tween_property(old, "volume_db", -50.0, time)
	tw.tween_callback(old.queue_free)


## The areas one can walk to, from the start through the free ways.
func open_areas() -> Dictionary:
	var out := {0: true}
	var nm := HordePlan.floor_of(horde.fight.game.map_id)
	if nm == null:
		return out
	var doors: Array = nm.get_meta("doors")
	var more := true
	while more:
		more = false
		for i in doors.size():
			if is_open(i) and out.has(doors[i][0]) != out.has(doors[i][1]):
				out[doors[i][0]] = true
				out[doors[i][1]] = true
				more = true
	return out


func at_gap(at: Vector3) -> bool:
	if open == 0:
		return false
	var plan := _plan()
	for i in plan.size():
		if not is_open(i):
			continue
		var d: Array = plan[i]
		var off: Vector3 = at - (d[0] as Vector3)
		var along := off.x if str(d[2]) == "x" else off.z
		var through := off.z if str(d[2]) == "x" else off.x
		if absf(through) < 0.85 and absf(along) < float(d[1]) * 0.5 + 0.6 and absf(off.y) < 1.6:
			return true
	return false


## What a thing costs this player, and what they read: [price, words, can it be had at all].
func _offer(p: Node, kind: int, i: int) -> Array:
	match kind:
		DOOR:
			var d: Array = _plan()[i]
			if int(d[3]) < 0: # (1.33.0) opened by a quest, never bought
				return [0, "%s is sealed: %s" % [str(d[4]).capitalize(), str(HordePlan.kit(horde.fight.game.map_id).get("door_hints", {}).get(i, HordePlan.kit(horde.fight.game.map_id).get("forge_quest", {}).get("hint", "something opens it")))], false] if not is_open(i) else [0, "", false]
			return [int(d[3]), "Open the way to %s" % d[4], not is_open(i)]
		GUN:
			var gun: int = _things[i][0]
			var price: int = HordePlan.PRICES[gun]
			if p.slot_of(gun) >= 0:
				var full: bool = p.spare_of(gun) >= Arsenal.spare(gun, p.is_better(gun))
				return [roundi(price * (0.5 if not p.is_better(gun) else 1.5)), "Rounds for the %s" % Arsenal.gun_name(gun) if not full else "Your pockets are full", not full]
			return [price, Arsenal.gun_name(gun), true]
	if kind != DOOR and kind != GUN and horde.quest.locked(i): # (1.33.0) the boss smashed it
		return [HordeQuest.MEND, "Mend the smashed %s" % horde.quest._thing_name(i), true]
	match kind:
		BOX:
			if not box.is_empty():
				if box[3] == 0:
					return [0, "", false]
				if box[0] != p.peer_id:
					var who: Node = horde.fight.game.get_player(box[0])
					return [0, "%s may take this" % (who.display_name if who != null else "Somebody else"), false]
				if box[1] < 0:
					return [0, "", false]
				return [0, "Take the %s%s" % [Arsenal.gun_name(box[1]), " (improved)" if box[2] == 1 else ""], true]
			return [HordePlan.PRICES[HordePlan.CRATE] if sale == 0 else SALE_PRICE, "A gun from the crate, whatever comes", true]
		BENCH:
			if power == 0 and _switched():
				return [0, "No power yet: the switch is in %s" % str(HordePlan.kit(horde.fight.game.map_id)["power"].get("room", "the house")), false]
			if power == 0:
				return [0, "Pull the breaker: power for the drinks and the forge", true]
			if not forge.is_empty():
				if forge[0] != p.peer_id:
					var who: Node = horde.fight.game.get_player(forge[0])
					return [0, "The forge is at work on %s's gun" % (who.display_name if who != null else "somebody"), false]
				if forge[2] == 0:
					return [0, "The forge is at work on your %s" % Arsenal.gun_name(forge[1]), false]
				return [0, "Take the %s" % Arsenal.forged_name(forge[1]), true]
			var gun: int = p.weapon
			if gun < 0:
				return [0, "", false]
			if p.is_better(gun) and not twice_forged(p, gun) and not HordePlan.kit(horde.fight.game.map_id).is_empty() and not horde.classic(): # (1.33.0) a second forging (1.35.1: not in Classic)
				return [TWICE, "Forge your %s again: rounds that shock" % Arsenal.forged_name(gun), true]
			if p.is_better(gun): # (1.32.0) the forge sells a forged gun its rounds
				var full: bool = p.spare_of(gun) >= Arsenal.spare(gun, true)
				var cost := HordePlan.FORGED_ROUNDS_CLASSIC if horde.classic() else HordePlan.FORGED_ROUNDS if HordePlan.PRICES.has(gun) else HordePlan.FORGED_ROUNDS_CRATE
				return [cost, "Rounds for your %s" % Arsenal.forged_name(gun) if not full else "Your pockets are full", not full]
			return [HordePlan.FORGE_CLASSIC if horde.classic() else HordePlan.PRICES[HordePlan.BENCH], "Forge your %s into the %s" % [Arsenal.gun_name(gun), Arsenal.forged_name(gun)], true]
		DRINK:
			var n: int = int(_things[i][0]) - HordePlan.DRINK
			if power == 0:
				return [0, "No power yet: pull the breaker on the Gun Forge" if not _switched() else "No power yet", false]
			if Perks.has(p.perks, n):
				return [0, "You have had a %s" % Perks.title(n), false]
			if empty(n):
				return [0, "The %s is all gone" % Perks.title(n), false]
			var most := int(horde.fight.game.rule("drinks"))
			if Perks.count(p.perks) >= most:
				return [0, "No drinks in this game" if most == 0 else "%d drinks are all you can hold" % most if most > 1 else "One drink is all you can hold", false]
			var alone := n == Perks.FRIEND and horde._folks().size() == 1
			return [int(Perks.LIST[n][2]) if not alone else PH.PERK_FRIEND_CHEAP,
				"%s: %s" % [Perks.title(n), "gets you up again by itself" if alone else str(Perks.LIST[n][1]).to_lower()], true]
	return [0, "", false]


## What this player stands in front of: [kind, number] or [].
func near(p: Node, slack := 0.0) -> Array:
	var at: Vector3 = p.global_position
	var fwd: Vector3 = -(p.head as Node3D).global_basis.z
	fwd.y = 0.0
	fwd = fwd.normalized()
	var best := []
	var worth := INF
	var plan := _plan()
	for i in plan.size():
		if is_open(i) or absf((plan[i][0] as Vector3).y - at.y) > 1.6:
			continue
		var d: Array = plan[i]
		var along := Vector3(1, 0, 0) if str(d[2]) == "x" else Vector3(0, 0, 1)
		var half := float(d[1]) * 0.5
		var spot: Vector3 = (d[0] as Vector3) + along * clampf((at - (d[0] as Vector3)).dot(along), -half, half)
		var to := (spot - at).slide(Vector3.UP)
		var far := to.length()
		if far < 1.75 + slack and far < worth and (slack > 0.0 or far < 0.5 or to.normalized().dot(fwd) > 0.25):
			worth = far
			best = [DOOR, i]
	for i in _things.size():
		var t: Array = _things[i]
		var spot: Vector3 = t[1]
		if absf(spot.y - at.y - (1.45 if int(t[0]) < HordePlan.CRATE else 0.0)) > 1.5:
			continue
		var to := (spot - at).slide(Vector3.UP)
		var far := to.length()
		if far < REACH + slack and far < worth and (slack > 0.0 or to.normalized().dot(fwd) > 0.35):
			worth = far
			best = [_kind_of(t[0]), i]
	return best


static func _kind_of(what: int) -> int:
	if what < HordePlan.CRATE:
		return GUN
	if what == HordePlan.CRATE:
		return BOX
	return BENCH if what == HordePlan.BENCH else DRINK


func prompt(me: Node) -> Array:
	var n := near(me)
	if n.is_empty():
		return []
	var o := _offer(me, n[0], n[1])
	if o[1] == "":
		return []
	if not o[2]:
		return ["", o[1], 0.0, true]
	var price := int(o[0])
	return [Net.key_text("use"), o[1] + ("  ·  %d" % price if price > 0 else ""), 0.0, me.cash >= price]


## Owner: the use key.
func use_pressed(p: Node) -> void:
	var n := near(p)
	if n.is_empty():
		return
	var o := _offer(p, n[0], n[1])
	if not o[2] or int(o[0]) > p.cash:
		Sfx.play_ui(horde.fight.game, "denied", -6.0)
		return
	_buy.rpc_id(1, n[0], n[1])


@rpc("any_peer", "call_local", "reliable")
func _buy(kind: int, i: int) -> void:
	if not multiplayer.is_server() or not horde._on() or not horde.fight.live():
		return
	var p: Node = horde.fight.game.get_player(multiplayer.get_remote_sender_id())
	if p == null or not p.alive or p.down or p.team != PH.Team.HUNTER or kind < DOOR or kind > DRINK or i < 0 or i >= (_plan().size() if kind == DOOR else _things.size()):
		return
	if kind != DOOR and _kind_of(_things[i][0]) != kind:
		return
	var at: Vector3 = _plan()[i][0] if kind == DOOR else _things[i][1]
	var wide: float = float(_plan()[i][1]) * 0.5 if kind == DOOR else 0.0
	var o := _offer(p, kind, i)
	if at.distance_to(p.global_position + Vector3.UP * (1.45 if kind == GUN else 0.0)) > REACH + wide + 1.3 or not o[2] or p.cash < int(o[0]):
		return
	p.cash -= int(o[0])
	if kind != DOOR and kind != GUN and horde.quest.locked(i): # (1.33.0) mended
		horde.quest.unlock(p)
		return
	match kind:
		DOOR:
			_free_way(i)
			horde.fight.game._feed.rpc("%s opened the way to %s" % [p.display_name, _plan()[i][4]])
			print("[PH] horde: %s opens the way to %s" % [p.display_name, _plan()[i][4]])
		GUN:
			give_gun(p, _things[i][0], false)
		BOX:
			if box.is_empty():
				_roll(p)
				box_paid = int(o[0])
			else:
				give_gun(p, box[1], box[2] == 1)
				box = PackedInt32Array()
		BENCH:
			if power == 0:
				power = 1
				_powered.rpc(p.display_name)
				print("[PH] horde: %s turns the power on" % p.display_name)
			elif forge.is_empty() and p.weapon >= 0 and p.is_better(p.weapon) and not twice_forged(p, p.weapon) and not HordePlan.kit(horde.fight.game.map_id).is_empty() and not horde.classic():
				_twice[p.peer_id] = int(_twice.get(p.peer_id, 0)) | (1 << p.weapon) # (1.33.0) forged again: rounds that shock, and full
				p.set_rounds(p.weapon, p.mag_full(p.weapon), Arsenal.spare(p.weapon, true))
				_forged_twice.rpc_id(p.peer_id, p.weapon)
				print("[PH] horde: %s forges the %s a second time" % [p.display_name, Arsenal.forged_name(p.weapon)])
			elif forge.is_empty() and p.weapon >= 0 and p.is_better(p.weapon): # (1.32.0) rounds for a forged gun
				p.set_rounds(p.weapon, p.mag_of(p.weapon), Arsenal.spare(p.weapon, true))
				print("[PH] horde: %s buys rounds for the %s at the forge" % [p.display_name, Arsenal.forged_name(p.weapon)])
			elif forge.is_empty():
				_forge_in(p)
			else:
				give_gun(p, forge[1], true)
				print("[PH] horde: %s takes the %s out of the forge" % [p.display_name, Arsenal.forged_name(forge[1])])
				forge = PackedInt32Array()
		DRINK:
			var n: int = int(_things[i][0]) - HordePlan.DRINK
			p.perks = Perks.with(p.perks, n)
			if n == Perks.TOUGH:
				p.max_health = roundi(int(horde.fight.game.rule("health")) * PH.PERK_TOUGH)
				p.health = p.max_health
	if kind != DOOR:
		print("[PH] horde: %s buys %s" % [p.display_name, o[1]])
	_sold.rpc(kind, i, p.peer_id)


## The gun in the hands goes into the forge. Who has another gun holds that one meanwhile; who has only this one keeps it in
## the hands until the forge gives it back.
func _forge_in(p: Node) -> void:
	var gun: int = p.weapon
	forge = PackedInt32Array([p.peer_id, gun, 0])
	_forge_t = 0.0
	var other: int = p.gun_b if p.slot_of(gun) == 0 else p.gun_a
	if other < 0 or other == gun:
		return
	horde.fight.cancel_reload(p)
	if p.slot_of(gun) == 0:
		p.gun_a = -1
	else:
		p.gun_b = -1
	p.weapon = other
	p.take_guns.rpc_id(p.peer_id, p.gun_a, p.gun_b, other)


func _free_way(i: int) -> void:
	open |= 1 << i
	var areas := open_areas()
	var nm := HordePlan.floor_of(horde.fight.game.map_id)
	var doors: Array = nm.get_meta("doors")
	for k in doors.size(): # (the other boards between the same two places come down as well)
		if not is_open(k) and areas.has(doors[k][0]) and areas.has(doors[k][1]):
			open |= 1 << k


func _roll(p: Node) -> void:
	_box_t = 0.0
	var gun := Arsenal.any([p.gun_a, p.gun_b])
	var wonder := int(HordePlan.kit(horde.fight.game.map_id).get("wonder", -1)) # (1.33.0) the map's wonder weapon, now and then
	if wonder >= 0 and wonder != p.gun_a and wonder != p.gun_b and (not _thirds.has(p.peer_id) or int(_thirds[p.peer_id][0]) != wonder) and randf() < WONDER_ODDS:
		gun = wonder
	_rolls -= 1
	if _rolls <= 0 and sale == 0 and (HordePlan.kit(horde.fight.game.map_id).get("crates", []) as Array).size() > 1 and not Net.args.has("box"): # (1.33.0)
		box = PackedInt32Array([p.peer_id, -2, 0, 0])
		return
	if Net.args.has("box"): # test hook: --box=raygun, see Arsenal.called (1.33.0: --box=coil,cryo,tide takes turns)
		var names := str(Net.args["box"]).split(",")
		_box_turn += 1
		gun = maxi(Arsenal.called(names[_box_turn % names.size()]), 0)
	box = PackedInt32Array([p.peer_id, gun, int((randf() < 0.08 and not horde.classic()) or Net.args.has("box-forged")), 0]) # (1.32.0: was 0.28; a forged gun is the forge's work; --box-forged: always, a test hook)


## (1.33.0) Server: the drink is gone (they went down): so is the gun on their back.
func drop_third(p: Node) -> void:
	if _thirds.erase(p.peer_id):
		_third_is.rpc_id(p.peer_id, -1)


func third_of(p: Node) -> int:
	return int((_thirds.get(p.peer_id, [-1]) as Array)[0])


func twice_forged(p: Node, gun: int) -> bool:
	return gun >= 0 and int(_twice.get(p.peer_id, 0)) & (1 << gun) != 0


## Owner -> server: the gun in the hands and the one on the back change places.
@rpc("any_peer", "call_local", "reliable")
func _swap_third() -> void:
	if not multiplayer.is_server() or not horde._on():
		return
	var p: Node = horde.fight.game.get_player(multiplayer.get_remote_sender_id())
	if p == null or not p.alive or p.down or not _thirds.has(p.peer_id) or p.weapon < 0 or p.slot_of(p.weapon) < 0:
		return
	horde.fight.cancel_reload(p)
	var t: Array = _thirds[p.peer_id]
	var held: int = p.weapon
	_thirds[p.peer_id] = [held, p.mag_of(held), p.spare_of(held), int(p.is_better(held))]
	p.better &= ~(1 << held)
	if p.slot_of(held) == 1:
		p.gun_b = int(t[0])
	else:
		p.gun_a = int(t[0])
	if int(t[3]) == 1:
		p.better |= 1 << int(t[0])
	p.set_rounds(int(t[0]), int(t[1]), int(t[2]))
	p.weapon = int(t[0])
	p.take_guns.rpc_id(p.peer_id, p.gun_a, p.gun_b, p.weapon)
	_third_is.rpc_id(p.peer_id, held)


@rpc("authority", "call_local", "reliable")
func _third_is(gun: int) -> void:
	var me: Node = horde.fight.game.local_player()
	if me != null:
		me.set_meta("third", gun)


@rpc("authority", "call_local", "reliable")
func _forged_twice(gun: int) -> void:
	var me: Node = horde.fight.game.local_player()
	if me == null:
		return
	me.set_meta("twice", int(me.get_meta("twice", 0)) | (1 << gun))
	Sfx.play_ui(horde.fight.game, "forged_zap", -2.0)
	if horde.fight.game.hud:
		horde.fight.game.hud.fight.banner("Your %s is forged twice: its rounds shock" % Arsenal.forged_name(gun), Color(0.55, 0.85, 1.0))


## (1.33.0) The Chair came up: the crate laughs, flies off and lands at another of its spots; whoever paid gets it back.
func _crate_leaves() -> void:
	var p: Node = horde.fight.game.get_player(box[0])
	if p != null:
		p.cash += box_paid
	box = PackedInt32Array([box[0], -2, 0, 1]) # (the Chair stays up a moment)
	var spots: Array = HordePlan.kit(horde.fight.game.map_id).get("crates", [])
	var now := horde.quest.get_at(HordeQuest.S_CRATE)
	var next := (now + 1 + randi() % maxi(spots.size() - 1, 1)) % maxi(spots.size(), 1)
	_rolls = randi_range(ROLLS.x, ROLLS.y)
	get_tree().create_timer(4.5).timeout.connect(func() -> void:
		if horde._on() and horde.quest.state.size() > HordeQuest.S_CRATE:
			box = PackedInt32Array()
			horde.quest.state[HordeQuest.S_CRATE] = next
			print("[PH] horde: the crate moves to spot %d" % next))
	print("[PH] horde: the Chair: the crate leaves")


## A gun into somebody's hands (full). Somebody who has it already gets it better or filled up.
func give_gun(p: Node, gun: int, better: bool) -> void:
	var fight := horde.fight
	fight.cancel_reload(p)
	if p.slot_of(gun) < 0:
		if p.gun_a < 0:
			p.gun_a = gun
		elif p.gun_b < 0:
			p.gun_b = gun
		elif Perks.has(p.perks, Perks.TONIC) and not _thirds.has(p.peer_id): # (1.33.0) the gun not in the hands goes on the back
			var off: int = p.gun_b if p.weapon == p.gun_a else p.gun_a
			_thirds[p.peer_id] = [off, p.mag_of(off), p.spare_of(off), int(p.is_better(off))]
			p.better &= ~(1 << off)
			if p.slot_of(off) == 1:
				p.gun_b = gun
			else:
				p.gun_a = gun
			_third_is.rpc_id(p.peer_id, off)
		else:
			var old: int = p.weapon
			p.better &= ~(1 << maxi(old, 0))
			if p.slot_of(old) == 1:
				p.gun_b = gun
			else:
				p.gun_a = gun
	if better:
		p.better |= 1 << gun
	p.set_rounds(gun, Arsenal.mag(gun, p.is_better(gun)), Arsenal.spare(gun, p.is_better(gun)))
	p.weapon = gun
	p.take_guns.rpc_id(p.peer_id, p.gun_a, p.gun_b, gun)


# ------------------------------------------------------------------ server: presents

func maybe_drop(at: Vector3, sure: bool, only := -1) -> void:
	var want := sure or (Net.args.has("gifts") and randf() < 0.5) # test hook: --gifts
	var luck: float = MatchRules.GIFT_LUCK[int(horde.fight.game.rule("gifts"))]
	if luck <= 0.0 or (not want and (_made >= roundi(MOST_DROPS * luck) or randf() > (CHANCE_CLASSIC if horde.classic() else CHANCE) * luck)):
		return
	_made += 1
	_gift_ids += 1
	var kinds: int = GIFTS.size() if not HordePlan.kit(horde.fight.game.map_id).is_empty() else Gift.SALE # (1.33.0) the new ones on the new maps
	var kind := randi() % kinds
	if horde.classic(): # (1.35.1) all well again and the tip jar only from the quests and the bosses
		kind = [Gift.AMMO, Gift.SKULL, Gift.MONEY, Gift.NUKE, Gift.BOARDS, Gift.SALE][randi() % 6]
	if kind == Gift.NUKE and (sure or horde.beasts.size() < 4):
		kind = Gift.AMMO
	if only >= 0: # (1.32.0: the last of a frenzy always leaves full ammo)
		kind = only
	_gifts[_gift_ids] = [kind, at, LIES]
	_left_behind.rpc(_gift_ids, kind, at)
	print("[PH] horde: a present: %s" % GIFTS[kind][0])


func _unwrap(kind: int, by: Node) -> void:
	print("[PH] horde: %s picks up: %s" % [by.display_name, GIFTS[kind][0]])
	var all: Array = horde._folks().filter(func(p: Node) -> bool: return p.alive)
	match kind:
		Gift.AMMO:
			for p in all:
				for g: int in [p.gun_a, p.gun_b]:
					if g >= 0:
						p.set_rounds(g, maxi(p.mag_of(g), Arsenal.mag(g, p.is_better(g))) if not p.reloading else p.mag_of(g), Arsenal.spare(g, p.is_better(g)))
				p.grenades_left = maxi(p.grenades_left, 3)
		Gift.SKULL:
			_insta_t = BOON_CLASSIC if horde.classic() else BOON
			insta = int(_insta_t)
		Gift.MONEY:
			_twice_t = BOON_CLASSIC if horde.classic() else BOON
			twice = int(_twice_t)
		Gift.NUKE:
			for z: Horde.Beast in horde.beasts.values():
				if ZombieBody.is_boss(z.kind):
					z.hp = maxi(z.hp - roundi(z.most * 0.3), 1)
					horde.boss = ceili(100.0 * z.hp / z.most)
				else:
					var made := _made
					_made = MOST_DROPS
					horde.kill(z, null, false, (z.at - (by as Node3D).global_position).slide(Vector3.UP).normalized(), 1.0, Firefight.BY_GRENADE)
					_made = made
			for p in all:
				horde.fight._medal.rpc_id(p.peer_id, "", horde._pay(p, 400))
		Gift.KIT:
			horde.all_up()
			for p in all:
				p.health = p.max_health
		Gift.SALE:
			_sale_t = SALE
			sale = int(SALE)
		Gift.BOARDS:
			horde.windows.board_all()
			for p in all:
				horde.fight._medal.rpc_id(p.peer_id, "", horde._pay(p, 200))
		Gift.TIP:
			for p in all:
				horde.fight._medal.rpc_id(p.peer_id, "", horde._pay(p, 500))


@rpc("authority", "call_local", "reliable")
func _left_behind(id: int, kind: int, at: Vector3) -> void:
	if Fx.off(): # (practice bots want to know about it too)
		_shown[id] = [null, kind, at, 0.0]
		return
	var n := Node3D.new()
	add_child(n)
	n.global_position = at + Vector3.UP * 0.85
	var path := "res://assets/fps/%s.glb" % GIFTS[kind][1]
	if not ResourceLoader.exists(path):
		path = "res://assets/fps/money.glb"
	if ResourceLoader.exists(path):
		var m := (load(path) as PackedScene).instantiate() as Node3D
		var k: float = GIFTS[kind][3]
		m.scale = Vector3.ONE * k
		m.position.y = -0.2 * k
		n.add_child(m)
		for mi: MeshInstance3D in m.find_children("*", "MeshInstance3D", true, false):
			mi.material_overlay = _glow_skin()
	var l := OmniLight3D.new()
	l.light_color = Color(0.55, 1.0, 0.35)
	l.light_energy = 1.1
	l.omni_range = 2.8
	n.add_child(l)
	_shown[id] = [n, kind, at, 0.0]
	Sfx.play_at(horde.fight.game, "objective", at + Vector3.UP, -2.0, 8.0)


static var _glow_mat: ShaderMaterial


## Presents shine green round the edges.
static func _glow_skin() -> ShaderMaterial:
	if _glow_mat == null:
		_glow_mat = ShaderMaterial.new()
		_glow_mat.shader = Fx.shader("present", """shader_type spatial;
render_mode unshaded, blend_add, shadows_disabled;
void fragment() {
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.4);
	ALBEDO = vec3(0.42, 1.0, 0.22) * (edge * (1.0 + 0.35 * sin(TIME * 4.0)) + 0.03);
}""")
	return _glow_mat


## Picked up by `who`, or gone by itself (0).
@rpc("authority", "call_local", "reliable")
func _took(id: int, who: int) -> void:
	if not _shown.has(id):
		return
	var s: Array = _shown[id]
	_shown.erase(id)
	var at: Vector3 = s[2]
	if s[0] == null:
		return
	(s[0] as Node).queue_free()
	if who == 0:
		return
	var game: Node = horde.fight.game
	var kind: int = s[1]
	Sfx.play_ui(game, "powerup", -3.0)
	Sfx.play_voice(game, GIFTS[kind][2], 0.35)
	Fx.ring(game, at + Vector3.UP * 0.4, Color(0.6, 1.0, 0.4, 0.8), 2.6, 0.4, 0.14)
	if game.hud and kind != Gift.NUKE:
		game.hud.fight.banner(GIFTS[kind][0], Color.WHITE)
	if kind == Gift.NUKE:
		Sfx.play_at(game, "blast", at, 2.0, 60.0, false)
		Fx.light(game, at + Vector3.UP * 1.6, Color(1.0, 0.95, 0.8), 14.0, 45.0, 0.9)
		var me: Node = game.local_player()
		if me != null and me.camera != null:
			me.add_camera_shake(5.0, 0.7)


@rpc("authority", "call_local", "reliable")
func _sold(kind: int, i: int, who := 0) -> void:
	var game: Node = horde.fight.game
	var at: Vector3 = (_plan()[i][0] as Vector3) + Vector3.UP if kind == DOOR else (_things[i][1] as Vector3) + Vector3.UP * (1.0 if kind != GUN else 0.0)
	match kind:
		DOOR:
			Sfx.play_at(game, "buy", at, -4.0)
		GUN:
			Sfx.play_at(game, "buy", at, -2.0)
		BOX:
			if not box.is_empty() and box[3] == 0 or _box_t_here <= 0.0:
				Sfx.play_at(game, "chest", at, 0.0, 8.0)
			Sfx.play_at(game, "buy", at, -5.0)
		BENCH: # (the forge's own sounds come with what it does: _run_forge)
			Sfx.play_at(game, "buy", at, -5.0)
			if _fx.has(i):
				(_fx[i] as MachineFx).bought()
		DRINK:
			Sfx.play_at(game, "drink", at, 0.0, 6.0)
			if _fx.has(i):
				(_fx[i] as MachineFx).bought()
			_hush(0.5)
			var n := clampi(int(_things[i][0]) - HordePlan.DRINK, 0, Perks.COUNT - 1)
			var tune := "sting_" + Perks.key(n)
			get_tree().create_timer(1.2).timeout.connect(func() -> void: Sfx.play_at(game, tune, at, -2.0, 5.0))
			var me: Node = game.local_player()
			if who != 0 and me != null and me.peer_id == who: # (1.33.1) the bottle in your own hand, gone in one, then the burp
				if me.hands != null:
					me.hands.drink(Perks.LIST[n][3])
				if me.gunner != null: # (no shooting with the bottle at your lips: the gun is down)
					me.gunner.hold_fire(ViewGun.DRINK_TIME - 0.25)
				get_tree().create_timer(ViewGun.DRINK_TIME + 0.1).timeout.connect(func() -> void: Sfx.play_ui(game, "burp", -3.0))


# ------------------------------------------------------------------ every screen: building it

func _clear() -> void:
	for c in get_children():
		c.queue_free()
	_built_for = null
	_doors.clear()
	_links.clear()
	_things.clear()
	_nodes.clear()
	_flying.clear()
	_shown.clear()
	_box_guns.clear()
	_lights.clear()
	_fx.clear()
	_forge_fx = null
	_song = null
	_song_at = -1
	_lid = null
	_joke = null
	_beams.clear()
	_crate_at = -1
	_box_light = null
	_box_t_here = 0.0
	_forge = null
	_forge_gun = null
	_forge_light = null
	_forge_hum = null
	_forge_body = null
	_forge_press = null
	_forge_orbs.clear()
	_breaker = null
	_lever = null
	_breaker_lamp = null
	_forge_shown = PackedInt32Array()


func _build() -> void:
	var game: Node = horde.fight.game
	if game._map == null or _built_for == game._map:
		return
	_clear()
	_built_for = game._map
	Weapons.skin = clampi(game.map_id, 0, Weapons.SKINS.size() - 1) # (what the forge's guns wear on this map)
	horde._lay_floor()
	var nm := HordePlan.floor_of(game.map_id)
	if nm == null:
		return
	var plan := _plan()
	for i in plan.size():
		_doors.append(_boards(i, plan[i]) if not is_open(i) else {})
		_links.append(false)
	for g: Array in HordePlan.gaps(game.map_id):
		var l := NavigationLink3D.new()
		l.start_position = g[0]
		l.end_position = g[1]
		add_child(l)
	_things = []
	for t: Array in nm.get_meta("things"): # (1.32.0: the map's own wall guns)
		var mine := t.duplicate()
		mine[0] = HordePlan.wall_gun(game.map_id, int(t[0]))
		_things.append(mine)
	for t: Array in _things:
		_nodes.append(_stand(t))


func _process(delta: float) -> void:
	if not horde._on():
		if _built_for != null:
			_clear()
		return
	_build()
	if _built_for == null:
		return
	_t += delta
	for i in _doors.size():
		if not is_open(i):
			continue
		if not (_doors[i] as Dictionary).is_empty():
			_tear_down(i)
		if not _links[i]:
			_links[i] = true
			_link(i)
	_place_crate()
	if Fx.off():
		return
	if not _looked and Net.args.has("horde-look"):
		_looked = true
		_look_at_all(str(Net.args["horde-look"]))
	for f: Array in _flying.duplicate():
		var n: Node3D = f[0]
		f[3] = float(f[3]) + delta
		f[1] = (f[1] as Vector3) + Vector3.DOWN * 11.0 * delta
		n.global_position += (f[1] as Vector3) * delta
		var spin: Vector3 = f[2]
		if spin.length() > 0.01:
			n.quaternion = (Quaternion(spin.normalized(), spin.length() * delta) * n.quaternion).normalized()
		if n.global_position.y < float(f[4]) and (f[1] as Vector3).y < 0.0:
			n.global_position.y = float(f[4])
			f[1] = Vector3((f[1] as Vector3).x * 0.45, -(f[1] as Vector3).y * 0.25, (f[1] as Vector3).z * 0.45)
			f[2] = (f[2] as Vector3) * 0.3
		if float(f[3]) > 2.4:
			n.scale = Vector3.ONE * maxf(1.0 - (float(f[3]) - 2.4) / 0.5, 0.02)
		if float(f[3]) > 2.9:
			n.queue_free()
			_flying.erase(f)
	for id: int in _shown:
		var s: Array = _shown[id]
		s[3] = float(s[3]) + delta
		var n: Node3D = s[0]
		n.rotation.y = _t * 2.0
		n.position.y = (s[2] as Vector3).y + 0.85 + sin(_t * 2.6 + id) * 0.07
		n.scale = Vector3.ONE * minf(float(s[3]) * 4.0, 1.0)
		n.visible = float(s[3]) < LIES - 6.0 or fmod(float(s[3]), 0.5 if float(s[3]) < LIES - 2.5 else 0.24) > 0.1
	_run_box(delta)
	_run_forge(delta)
	_glow()


## The machines' light breathes, beats with the song of the one that sings, and is out where nothing is left.
func _glow() -> void:
	if _lever != null and (_lever.rotation.x > 0.0) != (power == 1): # (the power is synced: a screen that joined late)
		_show_power()
	for l: Array in _lights:
		var k := 0.92 + 0.08 * sin(_t * 2.1 + float(l[2]) * 1.7)
		if _song_at >= 0 and int(_things[_song_at][0]) - HordePlan.DRINK == int(l[2]):
			k = 1.15 + 0.45 * absf(sin(_t * 6.4))
		if empty(l[2]):
			k = 0.04
		elif power == 0:
			k = 0.06 + 0.04 * float(sin(_t * 23.0 + float(l[2])) > 0.93) # (a weak flicker: there is no power)
		for mat: BaseMaterial3D in l[0]:
			mat.emission_energy_multiplier = float(l[1]) * k
		(l[3] as OmniLight3D).light_energy = float(l[4]) * k
		(l[5] as MachineFx).beat = k


func _link(i: int) -> void:
	var d: Array = _plan()[i]
	var along := Vector3(1, 0, 0) if str(d[2]) == "x" else Vector3(0, 0, 1)
	var n := maxi(floori(float(d[1]) / 1.3), 1)
	for k in n:
		var off := along * ((k + 0.5) / n - 0.5) * maxf(float(d[1]) - 0.8, 0.0) if n > 1 else Vector3.ZERO
		var two := HordePlan.sides(d, 0.62)
		var l := NavigationLink3D.new()
		l.start_position = (two[0] as Vector3) + off
		l.end_position = (two[1] as Vector3) + off
		add_child(l)


# ------------------------------------------------------------------ the boards

func _boards(i: int, d: Array) -> Dictionary:
	var c: Vector3 = d[0]
	var w: float = d[1]
	var turn := 0.0 if str(d[2]) == "x" else PI * 0.5
	var space := get_world_3d().direct_space_state
	var high := 2.3
	var lintel := space.intersect_ray(PhysicsRayQueryParameters3D.create(c + Vector3.UP * 0.5, c + Vector3.UP * 3.2, PH.LAYER_WORLD))
	if not lintel.is_empty():
		high = clampf((lintel["position"] as Vector3).y - c.y, 1.7, 2.6)
	var ground := space.intersect_ray(PhysicsRayQueryParameters3D.create(c + Vector3.UP * 0.5, c + Vector3.DOWN * 0.7, PH.LAYER_WORLD))
	if not ground.is_empty():
		c.y = (ground["position"] as Vector3).y
	var xf := Transform3D(Basis(Vector3.UP, turn), c)
	var body := StaticBody3D.new()
	body.collision_layer = PH.LAYER_WORLD
	body.collision_mask = 0
	body.name = "Boards%d" % i
	var shape := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(w + 0.1, high, 0.16)
	shape.shape = b
	shape.position.y = high * 0.5
	body.add_child(shape)
	add_child(body)
	body.global_transform = xf
	if Fx.off():
		return {"body": body, "look": null, "planks": [], "at": c}
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([horde.fight.game.map_id, i])
	var planks := [] # [transform in the world, size, wood]
	var posts := ceili(w / 1.7) if w > 2.6 else 1
	for k in posts - 1: # (something to nail them to)
		var x := (float(k + 1) / posts - 0.5) * w
		planks.append([xf * Transform3D(Basis(Vector3.BACK, rng.randf_range(-0.02, 0.02)), Vector3(x, high * 0.5, 0.0)), Vector3(0.12, high, 0.09), 1])
	for k in posts:
		var mid := ((k + 0.5) / posts - 0.5) * w
		var part := w / posts
		var y := 0.14
		while y < high - 0.08:
			var tall := rng.randf_range(0.17, 0.235)
			var front := 1.0 if rng.randf() < 0.65 else -1.0
			var lean := rng.randf_range(-0.055, 0.055) / maxf(part / 1.8, 1.0)
			planks.append([xf * Transform3D(Basis(Vector3.BACK, lean), Vector3(mid + rng.randf_range(-0.03, 0.03), y + tall * 0.5, front * rng.randf_range(0.055, 0.075))),
				Vector3(part + rng.randf_range(0.02, 0.2), tall, rng.randf_range(0.024, 0.034)), rng.randi() % 3])
			y += tall + rng.randf_range(0.015, 0.075)
		for side: float in [-1.0, 1.0]: # one across the others on either side
			var slope := atan2(high * 0.62, part) * (1.0 if rng.randf() < 0.5 else -1.0)
			planks.append([xf * Transform3D(Basis(Vector3.BACK, slope), Vector3(mid, high * 0.48, side * 0.105)), Vector3(Vector2(part, high * 0.62).length() * 0.94, 0.17, 0.028), rng.randi() % 3])
	var look := Node3D.new()
	add_child(look)
	for wood in 3:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var any := false
		for p: Array in planks:
			if int(p[2]) != wood:
				continue
			var m := BoxMesh.new()
			m.size = p[1]
			st.append_from(m, 0, p[0])
			any = true
		if not any:
			continue
		var mi := MeshInstance3D.new()
		mi.mesh = st.commit()
		mi.material_override = Materials.surface("wood", WOODS[wood])
		look.add_child(mi)
	var st := SurfaceTool.new() # the nails
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nail := CylinderMesh.new()
	nail.top_radius = 0.009
	nail.bottom_radius = 0.009
	nail.height = 0.008
	nail.radial_segments = 6
	nail.rings = 0
	for p: Array in planks:
		var s: Vector3 = p[1]
		if s.y > s.x:
			continue
		for e: float in [-1.0, 1.0]:
			for q: float in [-0.25, 0.25]:
				for face: float in [-1.0, 1.0]:
					st.append_from(nail, 0, (p[0] as Transform3D) * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(e * (s.x * 0.5 - 0.08), q * s.y, face * (s.z * 0.5 + 0.002))))
	var nails := MeshInstance3D.new()
	nails.mesh = st.commit()
	nails.material_override = Materials.surface("metal", Color(0.22, 0.21, 0.2))
	nails.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	nails.visibility_range_end = 14.0
	look.add_child(nails)
	for side: float in [-1.0, 1.0]:
		var face := xf * Transform3D(Basis(Vector3.UP, 0.0 if side > 0.0 else PI) * Basis(Vector3.BACK, rng.randf_range(-0.07, 0.07)), Vector3(rng.randf_range(-0.15, 0.15), minf(1.5, high - 0.35), side * 0.135))
		look.add_child(_cardboard(face, "%d" % int(d[3]), "to " + str(d[4]), 0.62))
	return {"body": body, "look": look, "planks": planks, "at": c}


## A torn piece of cardboard with a price on it. Its front looks along +Z of `at`.
func _cardboard(at: Transform3D, big: String, small: String, wide: float) -> Node3D:
	var n := Node3D.new()
	var mi := MeshInstance3D.new()
	var m := BoxMesh.new()
	m.size = Vector3(wide, wide * 0.52, 0.008)
	mi.mesh = m
	mi.material_override = Materials.surface("painted", Color(0.74, 0.58, 0.38))
	n.add_child(mi)
	for row: Array in [[big, wide * 0.085, 88, UiTheme.INK, true], [small, -wide * 0.15, 30, UiTheme.INK_SOFT, false]]:
		var l := Label3D.new()
		l.text = row[0]
		l.font = UiTheme.marker() if row[4] else UiTheme.body()
		l.font_size = row[2]
		l.outline_size = 0
		l.pixel_size = wide / 290.0 * minf(1.0, 250.0 / maxf((l.font as Font).get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, row[2]).x, 1.0))
		l.modulate = row[3]
		l.shaded = true
		l.double_sided = false
		l.position = Vector3(0, row[1], 0.006)
		l.visibility_range_end = 22.0
		n.add_child(l)
	n.transform = at
	return n


func _tear_down(i: int) -> void:
	var d: Dictionary = _doors[i]
	_doors[i] = {}
	(d["body"] as Node).queue_free()
	var at: Vector3 = d["at"]
	Sfx.play_at(horde.fight.game, "planks", at + Vector3.UP, 2.0, 10.0, false)
	if d["look"] == null:
		return
	(d["look"] as Node).queue_free()
	for p: Array in d["planks"]:
		var mi := MeshInstance3D.new()
		var m := BoxMesh.new()
		m.size = p[1]
		mi.mesh = m
		mi.material_override = Materials.surface("wood", WOODS[p[2]], false)
		add_child(mi)
		mi.global_transform = p[0]
		var out: Vector3 = (p[0] as Transform3D).basis.z * (1.0 if randf() < 0.5 else -1.0)
		_flying.append([mi, out * randf_range(1.2, 3.4) + Vector3(randf_range(-0.8, 0.8), randf_range(0.5, 2.6), randf_range(-0.8, 0.8)), Vector3(randf_range(-5, 5), randf_range(-3, 3), randf_range(-5, 5)), randf() * 0.4, at.y + 0.03])
	for k in 3:
		Fx.floor_dust(horde.fight.game, at + Vector3(randf_range(-0.6, 0.6), 0.1, randf_range(-0.6, 0.6)), 0.9, 1.4)
	Fx.emit(horde.fight.game, at + Vector3.UP, Fx.bit_mesh("chip"), {"amount": 30, "life": 0.9, "dir": Vector3.UP, "spread": 80.0, "vel": Vector2(1.5, 5.0), "radius": 0.7, "ramp": [WOODS[2], Color(WOODS[2], 0.0)]})


# ------------------------------------------------------------------ the things at the walls

func _stand(t: Array) -> Node3D:
	var what: int = t[0]
	var n := Node3D.new()
	add_child(n)
	n.global_transform = Transform3D(Basis(Vector3.UP, float(t[2])), t[1]) # (its front looks along -Z)
	if what >= HordePlan.CRATE:
		var body := StaticBody3D.new()
		body.collision_layer = PH.LAYER_WORLD
		body.collision_mask = 0
		var shape := CollisionShape3D.new()
		var b := BoxShape3D.new()
		b.size = HordePlan.size_of(what) if what != HordePlan.CRATE else Vector3(1.35, 0.7, 0.76)
		shape.shape = b
		shape.position.y = b.size.y * 0.5
		body.add_child(shape)
		n.add_child(body)
	if Fx.off():
		return n
	if what < HordePlan.CRATE:
		_hang_gun(n, what)
	elif what == HordePlan.CRATE:
		_set_crate(n)
	elif what == HordePlan.BENCH:
		_set_forge(n)
	else:
		_set_machine(n, what - HordePlan.DRINK)
	return n


func _model(file: String) -> Node3D:
	return (load("res://assets/fps/%s.glb" % file) as PackedScene).instantiate() as Node3D


func _lamp(at: Vector3, c: Color, energy: float, reach: float) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = c
	l.light_energy = energy
	l.omni_range = reach
	l.position = at
	l.distance_fade_enabled = true
	l.distance_fade_begin = 26.0
	l.distance_fade_length = 6.0
	return l


static func _box_of(root: Node3D) -> AABB:
	var out := AABB()
	var first := true
	for m: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		if not m.visible or m.mesh == null:
			continue
		var xf := Transform3D.IDENTITY
		var n: Node = m
		while n != root and n is Node3D:
			xf = (n as Node3D).transform * xf
			n = n.get_parent()
		var b := xf * m.get_aabb()
		out = b if first else out.merge(b)
		first = false
	return out


## The gun itself on a plank, with a chalk line around it.
func _hang_gun(n: Node3D, gun: int) -> void:
	var g := Weapons.make(gun, true)
	var b := _box_of(g)
	var long := b.size.z
	var board := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(maxf(long + 0.26, 0.62), b.size.y + 0.20, 0.11) # (as deep as the picture frames it is nailed over)
	board.mesh = bm
	board.material_override = Materials.surface("wood", Color(0.30, 0.22, 0.15), false)
	board.position = Vector3(0, 0, 0.033)
	n.add_child(board)
	var hold := Node3D.new()
	hold.add_child(g)
	g.position = -b.get_center()
	hold.rotation.y = PI * 0.5
	hold.position = Vector3(0, 0, -0.030 - b.size.x * 0.5)
	n.add_child(hold)
	var chalk := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(long * 1.07, b.size.y * 1.16)
	chalk.mesh = q
	var m := StandardMaterial3D.new()
	m.albedo_texture = load("res://assets/art/gun_%d_w.png" % gun)
	m.uv1_scale = Vector3(-1, 1, 1) # (the drawing looks the other way)
	m.albedo_color = Color(0.92, 0.95, 1.0, 0.7)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.emission_enabled = true
	m.emission = Color(0.6, 0.75, 1.0)
	m.emission_energy_multiplier = 0.35
	chalk.material_override = m
	chalk.rotation.y = PI
	chalk.position = Vector3(0, 0, -0.026)
	n.add_child(chalk)
	n.add_child(_cardboard(Transform3D(Basis(Vector3.UP, PI) * Basis(Vector3.BACK, 0.05), Vector3(0.0, -bm.size.y * 0.5 - 0.14, -0.004)), str(HordePlan.PRICES[gun]), Arsenal.gun_name(gun), 0.40))
	n.add_child(_lamp(Vector3(0, 0.35, -0.7), Color(0.85, 0.92, 1.0), 0.7, 2.2))


func _set_crate(n: Node3D) -> void:
	var m := _model("crate")
	n.add_child(m)
	var spots: Array = HordePlan.kit(horde.fight.game.map_id).get("crates", [])
	if spots.size() > 1: # (1.33.0) it moves: the Chair it leaves with, and a beam of light over where it stands
		var chair := load("res://assets/maps/manor/chair.glb") as PackedScene
		if chair != null:
			_joke = Node3D.new()
			var c := chair.instantiate() as Node3D
			c.scale = Vector3.ONE * 0.62
			c.position.y = -0.3
			c.rotation.y = PI * 0.5
			_joke.add_child(c)
			_joke.visible = false
			n.add_child(_joke)
		for i in spots.size():
			var beam := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = 0.3
			cm.bottom_radius = 0.22
			cm.height = 38.0
			cm.cap_top = false
			cm.cap_bottom = false
			beam.mesh = cm
			var bm := StandardMaterial3D.new()
			bm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			bm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
			bm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			bm.cull_mode = BaseMaterial3D.CULL_DISABLED
			bm.albedo_color = Color(0.45, 0.75, 1.0, 0.05)
			bm.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
			bm.distance_fade_min_distance = 2.0
			bm.distance_fade_max_distance = 9.0
			beam.material_override = bm
			beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(beam)
			beam.global_position = (spots[i][0] as Vector3) + Vector3.UP * 19.4
			_beams.append([beam, i])
	_lid = m.find_child("Lid*", true, false) as Node3D
	_box_light = _lamp(Vector3(0, 1.05, -0.55), Color(0.45, 0.8, 1.0), 1.1, 4.0)
	n.add_child(_box_light)
	for g: int in Arsenal.PRIMARY: # (every gun there is may come up out of it)
		var hold := Node3D.new()
		var gun := Weapons.make(g, true)
		var b := _box_of(gun)
		hold.add_child(gun)
		gun.position = -b.get_center()
		hold.rotation.y = PI * 0.5
		hold.visible = false
		n.add_child(hold)
		_box_guns.append([g, hold])
	n.add_child(_cardboard(Transform3D(Basis(Vector3.UP, PI) * Basis(Vector3.BACK, -0.06), Vector3(0.0, 0.33, -0.405)), str(HordePlan.PRICES[HordePlan.CRATE]), "a gun, whatever comes", 0.46))


## (1.33.0) The crate stands at the spot HordeQuest names; when that changes it rises, spinning, and comes down at the new one.
func _place_crate() -> void:
	var spots: Array = HordePlan.kit(horde.fight.game.map_id).get("crates", [])
	if spots.is_empty() or horde.quest.state.size() <= HordeQuest.S_CRATE:
		return
	var want := clampi(horde.quest.get_at(HordeQuest.S_CRATE), 0, spots.size() - 1)
	if want == _crate_at:
		return
	var ci := -1
	for i in _things.size():
		if int(_things[i][0]) == HordePlan.CRATE:
			ci = i
	if ci < 0 or ci >= _nodes.size():
		return
	var first := _crate_at < 0
	_crate_at = want
	var n: Node3D = _nodes[ci]
	var to := Transform3D(Basis(Vector3.UP, float(spots[want][1])), spots[want][0])
	_things[ci] = [HordePlan.CRATE, spots[want][0], float(spots[want][1])]
	if first or Fx.off():
		n.global_transform = to
		return
	var game: Node = horde.fight.game
	Sfx.play_at(game, "crate_tune", n.global_position + Vector3.UP, -2.0, 24.0)
	var tw := create_tween()
	tw.tween_property(n, "global_position", n.global_position + Vector3.UP * 5.0, 1.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(n, "rotation:y", n.rotation.y + TAU * 2.0, 1.7)
	tw.tween_callback(func() -> void:
		n.global_transform = to.translated(Vector3.UP * 4.0))
	tw.tween_property(n, "global_position", to.origin, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func() -> void:
		Sfx.play_at(game, "crate_land", to.origin + Vector3.UP * 0.4, 0.0, 26.0)
		Fx.emit(game, to.origin + Vector3.UP * 0.1, Fx.bit_mesh("fluff"), {"amount": 24, "life": 0.9, "dir": Vector3.UP, "spread": 85.0, "vel": Vector2(0.6, 2.2),
			"ramp": [Color(0.6, 0.55, 0.5, 0.7), Color(0.5, 0.45, 0.4, 0.0)]}))


func _set_forge(n: Node3D) -> void:
	_forge = n
	_forge_body = _model("forge")
	n.add_child(_forge_body)
	_forge_press = _forge_body.find_child("Press", true, false) as Node3D
	if _forge_press != null:
		_press_y = _forge_press.position.y
	_forge_light = _lamp(FORGE_SLOT + Vector3(0, 0.2, -0.4), Color(0.62, 0.3, 1.0), 0.55, 2.6)
	n.add_child(_forge_light)
	for at: Vector3 in FORGE_ORBS: # (the glass balls on top of the coils glow and crackle)
		var glows: Array = []
		for r: float in [0.092, 0.045]: # (a glow over the glass and a hot core in it)
			var ball := MeshInstance3D.new()
			var sm := SphereMesh.new()
			sm.radius = r
			sm.height = r * 2.0
			ball.mesh = sm
			var m := StandardMaterial3D.new()
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			m.albedo_color = Color(0.72, 0.42, 1.0, 0.5) if r > 0.05 else Color(1.0, 0.86, 1.0, 0.9)
			ball.material_override = m
			ball.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			ball.position = at
			n.add_child(ball)
			glows.append(m)
		var l := _lamp(at, Color(0.66, 0.36, 1.0), 0.3, 1.4)
		n.add_child(l)
		_forge_orbs.append([glows[0], glows[1], l])
	_forge_fx = MachineFx.new()
	n.add_child(_forge_fx)
	_forge_fx.model = _forge_body
	_forge_fx.orbs = FORGE_ORBS.duplicate()
	_forge_fx.chamber = FORGE_SLOT + Vector3(0, 0.08, 0)
	_forge_fx.setup("forge", Color(0.62, 0.3, 1.0))
	_fx[_nodes.size()] = _forge_fx
	_plate(n, ["Gun Forge", FORGE_PLATE[0], FORGE_PLATE[1], Color(0.96, 0.8, 0.42), 0.0])
	n.add_child(_cardboard(Transform3D(Basis(Vector3.UP, PI), Vector3(0.05, 0.30, -0.375)), str(HordePlan.PRICES[HordePlan.BENCH]), "a better gun", 0.34))
	_forge_hum = AudioStreamPlayer3D.new()
	_forge_hum.stream = Sfx.stream("hum_forge_loop")
	_forge_hum.bus = Sfx.bus("Effects")
	_forge_hum.volume_db = -15.0
	_forge_hum.unit_size = 2.5
	_forge_hum.max_distance = 14.0
	_forge_hum.position = Vector3(0, 0.9, -0.3)
	_forge_hum.autoplay = true
	n.add_child(_forge_hum)
	if not _switched():
		_make_breaker(n)


## (1.32.0) The power for the drinks and the forge: a grey breaker box on the forge's side (the side with room), its red
## lever down while there is none and up once somebody pulls it; a small lamp on it red, then green.
func _make_breaker(n: Node3D) -> void:
	var space := n.get_world_3d().direct_space_state
	var side := 1.0
	for x: float in [1.0, -1.0]:
		var from := n.to_global(Vector3(x * 0.92, 1.0, -0.2))
		if space.intersect_ray(PhysicsRayQueryParameters3D.create(from, n.to_global(Vector3(x * 1.25, 1.0, -0.2)), PH.LAYER_WORLD)).is_empty():
			side = x
			break
	_breaker = Node3D.new()
	_breaker.name = "Breaker"
	n.add_child(_breaker)
	_breaker.position = Vector3(side * 0.9, 0.98, -0.18)
	_breaker.rotation.y = -side * PI * 0.5 # (its face looks out of the side)
	var grey := Materials.surface("painted_metal", Color(0.46, 0.49, 0.44), false)
	var dark := Materials.surface("dark_steel", Color(0.22, 0.22, 0.24), false)
	var red := Materials.surface("painted", Color(0.78, 0.12, 0.08), false)
	_breaker.add_child(_bit(BoxMesh, Vector3(0.30, 0.40, 0.09), Vector3(0, 0, -0.045), grey))
	_breaker.add_child(_bit(BoxMesh, Vector3(0.24, 0.05, 0.012), Vector3(0, 0.14, -0.095), Materials.surface("painted", Color(0.95, 0.78, 0.1), false))) # its label strip
	_breaker.add_child(_bit(BoxMesh, Vector3(0.05, 0.22, 0.04), Vector3(0, -0.02, -0.105), dark)) # the slot the lever runs in
	_lever = Node3D.new()
	_lever.position = Vector3(0, -0.02, -0.11)
	_breaker.add_child(_lever)
	_lever.add_child(_bit(BoxMesh, Vector3(0.025, 0.025, 0.16), Vector3(0, 0, -0.08), dark))
	var grip := _bit(CylinderMesh, Vector3(0.03, 0.15, 0.03), Vector3(0, 0, -0.165), red)
	grip.rotation.z = PI * 0.5
	_lever.add_child(grip)
	_breaker_lamp = StandardMaterial3D.new()
	_breaker_lamp.emission_enabled = true
	_breaker_lamp.emission_energy_multiplier = 2.2
	_breaker.add_child(_bit(SphereMesh, Vector3(0.035, 0.035, 0.035), Vector3(0.1, -0.14, -0.1), _breaker_lamp))
	_show_power()


func _bit(kind: Variant, size: Vector3, at: Vector3, mat: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var mesh: PrimitiveMesh = kind.new()
	if mesh is BoxMesh:
		(mesh as BoxMesh).size = size
	elif mesh is CylinderMesh:
		(mesh as CylinderMesh).top_radius = size.x * 0.5
		(mesh as CylinderMesh).bottom_radius = size.x * 0.5
		(mesh as CylinderMesh).height = size.y
	elif mesh is SphereMesh:
		(mesh as SphereMesh).radius = size.x
		(mesh as SphereMesh).height = size.x * 2.0
	m.mesh = mesh
	m.material_override = mat
	m.position = at
	return m


## (1.33.0) The map has its own power switch (HordeQuest draws it).
func _switched() -> bool:
	return HordePlan.kit(horde.fight.game.map_id).has("power")


func _show_power() -> void:
	if _lever == null:
		return
	_lever.rotation.x = 0.75 if power == 1 else -0.75 # (up: on)
	var c := Color(0.3, 1.0, 0.35) if power == 1 else Color(1.0, 0.18, 0.1)
	_breaker_lamp.albedo_color = c
	_breaker_lamp.emission = c
	if _forge_hum != null:
		_forge_hum.stream_paused = power == 0


## The forge on every screen, from what it is doing (synced): the gun slides in onto the tray under the hammer, which comes down
## three times with sparks; it slides out again wearing the map's skin and waits, and sinks back if nobody takes it.
func _run_forge(delta: float) -> void:
	if _forge == null:
		return
	var game: Node = horde.fight.game
	var mouth: Vector3 = _forge.to_global(FORGE_SLOT + Vector3(0, 0.08, -0.1))
	if forge != _forge_shown:
		var was := _forge_shown
		_forge_shown = forge.duplicate()
		_forge_here = 0.0
		if _forge_gun != null:
			_forge_gun.queue_free()
			_forge_gun = null
		if not forge.is_empty():
			var hold := Node3D.new()
			var g := Weapons.make(forge[1], true)
			if forge[2] == 1:
				Weapons.paint(g, 0, Weapons.skin)
			var b := _box_of(g)
			hold.add_child(g)
			g.position = -b.get_center()
			# standing on the tray, muzzle to the left and its side to whoever stands at the forge; long ones made to fit the chamber
			var k := minf(0.86 / maxf(b.size.z, 0.01), 1.0)
			hold.basis = Basis(Vector3(0, 0, -1), Vector3(0, 1, 0), Vector3(1, 0, 0)).scaled(Vector3.ONE * k)
			_forge_lift = b.size.y * k * 0.5
			_forge.add_child(hold)
			_forge_gun = hold
			if forge[2] == 0:
				Sfx.play_at(game, "forge_in", mouth, 0.0, 7.0)
				Sfx.play_at(game, "forge_tune", mouth, -3.0, 7.0)
			else:
				Sfx.play_at(game, "forge_out", mouth, 0.0, 7.0)
				_sparks(mouth, 34, Color(2.6, 1.8, 3.6))
		elif not was.is_empty() and was[2] == 1:
			var who: Node = game.get_player(was[0])
			if who != null and who.is_better(was[1]): # (taken: the light it leaves behind)
				_sparks(_forge.to_global(FORGE_FRONT), 18, Color(2.4, 1.6, 3.2))
	_forge_here += delta
	var k := _forge_here
	var glow := 0.9 + 0.1 * sin(_t * 1.8)
	var hit := 0.0
	var press := 0.0 # the hammer: up a little before each blow, down at it, back after
	var busy := not forge.is_empty() and forge[2] == 0
	if busy:
		for h: float in FORGE_HITS:
			if k >= h and k - delta < h:
				_sparks(mouth + Vector3.UP * 0.1, 26, Color(3.0, 1.8, 0.7))
				_forge_fx.strike()
			if k >= h:
				hit = maxf(hit, 1.0 - clampf((k - h) / 0.3, 0.0, 1.0))
			if k >= h - 0.3 and k < h:
				press = maxf(press, smoothstep(h - 0.3, h - 0.04, k) * 0.7)
			elif k >= h and k < h + 0.45:
				press = minf(press, -1.0 + smoothstep(h + 0.06, h + 0.45, k))
		glow = 1.3 + 0.5 * absf(sin(_t * 9.0)) + hit * 3.0
	elif not forge.is_empty():
		glow = 2.2 + 0.4 * sin(_t * 3.0)
	_forge_light.light_energy = glow * 0.5 # (any more and the whole room goes purple)
	_forge_fx.busy = busy
	_forge_fx.hit = hit
	_forge_fx.beat = 0.8 + 0.25 * glow
	_forge_fx.gun_at = _forge_gun.position if _forge_gun != null and not busy and _forge_gun.visible else Vector3.INF
	_forge_body.position = Vector3(0, -0.012 * hit * hit, 0) # (the whole thing jumps under the blow)
	if _forge_press != null:
		_forge_press.position.y = _press_y + FORGE_SLAM * press
	for o: Array in _forge_orbs:
		var i := float(_forge_orbs.find(o))
		var crackle := 0.8 + 0.2 * sin(_t * 3.1 + i * 2.0) + 0.12 * sin(_t * 17.0 + i) + (0.5 * absf(sin(_t * 23.0 + i)) if busy or hit > 0.0 else 0.0)
		(o[0] as StandardMaterial3D).albedo_color.a = 0.42 * crackle
		(o[1] as StandardMaterial3D).albedo_color.a = 0.8 * crackle
		(o[2] as OmniLight3D).light_energy = 0.3 * crackle
	if _forge_gun != null:
		var front := FORGE_FRONT
		var out := 0.0 # 0 = on the tray, 1 = floating in front
		if busy:
			out = 1.0 - smoothstep(0.1, 1.0, k) # in it goes
		else:
			var late := clampf((k - FORGE_WAIT + 2.0) / 2.0, 0.0, 1.0) # ...out it comes, and back in when nobody came for it
			out = smoothstep(0.0, 0.8, k) * (1.0 - smoothstep(0.0, 1.0, late))
			_forge_gun.visible = late < 0.98
		_forge_gun.position = (FORGE_SLOT + Vector3.UP * _forge_lift).lerp(front, out) + Vector3(0, hit * 0.015 + sin(_t * 2.2) * 0.015 * out, 0)
		_forge_gun.rotation.y = PI * 0.5 + sin(_t * 1.3) * 0.22 * out # (it turns a little this way and that, to show itself off)


func _sparks(at: Vector3, many: int, hot: Color) -> void:
	if Fx.off():
		return
	Fx.emit(horde.fight.game, at, Fx.bit_mesh("chip"), {"amount": many, "life": 0.55, "dir": Vector3.UP, "spread": 75.0,
		"vel": Vector2(1.2, 4.2), "scale": Vector2(0.25, 0.6), "ramp": [hot, Color(hot.r * 0.5, hot.g * 0.3, hot.b * 0.5, 0.0)]})


func _run_box(delta: float) -> void:
	if _lid == null:
		return
	var on := not box.is_empty()
	_box_t_here = _box_t_here + delta if on else 0.0
	_lid_angle = move_toward(_lid_angle, 1.85 if on else 0.0, delta * (4.2 if on else 5.5))
	_lid.rotation.x = -_lid_angle * _lid_way()
	_box_light.light_energy = lerpf(1.9, 3.4, clampf(_lid_angle / 1.8, 0.0, 1.0))
	var show := -1
	if _joke != null: # (1.33.0) the Chair comes up instead of a gun: the crate moves on
		var joke := on and box[1] < 0 and (box[3] == 1 or _box_t_here >= ROLL * 0.96)
		if joke and not _joke.visible:
			Sfx.play_at(horde.fight.game, "crate_leave", _joke.global_position + Vector3.UP * 0.5, 0.0, 30.0)
		_joke.visible = joke
		if joke:
			_joke.position = Vector3(0, 0.35 + 0.95 * smoothstep(0.0, ROLL * 0.85, _box_t_here) + sin(_t * 9.0) * 0.03, 0)
			_joke.rotation.z = sin(_t * 7.0) * 0.12
	for b: Array in _beams:
		(b[0] as Node3D).visible = sale > 0 or int(b[1]) == _crate_at
	if on:
		show = box[1]
		if box[3] == 0: # they roll by, slower and slower
			var k := clampf(_box_t_here / ROLL, 0.0, 1.0)
			show = Arsenal.PRIMARY[floori(22.0 * (1.0 - pow(1.0 - k, 2.2))) % Arsenal.PRIMARY.size()] if k < 0.96 else box[1]
	for g: Array in _box_guns:
		var h: Node3D = g[1]
		var was_visible := h.visible
		h.visible = int(g[0]) == show
		if h.visible and not was_visible or h.visible and on and box[3] == 1 and h.get_meta("forged", false) != (box[2] == 1):
			h.set_meta("forged", on and box[3] == 1 and box[2] == 1)
			Weapons.paint(h.get_child(0) as Node3D, 0, Weapons.skin if bool(h.get_meta("forged")) else -1)
		if h.visible:
			var up := smoothstep(0.0, ROLL * 0.85, _box_t_here) if box[3] == 0 else 1.0 - clampf((_box_t_here - ROLL - 1.5) / WAITS, 0.0, 1.0) * 0.45
			h.position = Vector3(0, 0.35 + 0.95 * up + sin(_t * 2.2) * 0.02, 0)
	if on and box[3] == 1:
		_box_light.light_color = Color(1.0, 0.62, 0.2) if box[2] == 1 else Color(0.45, 0.8, 1.0)
	elif not on:
		_box_light.light_color = Color(0.45, 0.8, 1.0)


## Which way the lid opens: its free edge is at the front.
func _lid_way() -> float:
	return 1.0


static var _tins := {}
const GLOW := 0.16
## What is written on each machine's blank plate (measured on the models, 1.31.0): [text ("price" = what it costs), the middle,
## how wide and high it may be, ink, degrees it leans back].
const PLATES := [
	[["Tough Tea", Vector3(0.0, 1.224, -0.268), Vector2(0.38, 0.15), Color(0.45, 0.06, 0.04), 0.0]],
	[["Quick Cola", Vector3(0.0, 1.455, -0.249), Vector2(0.42, 0.15), Color(0.08, 0.26, 0.12), 0.0]],
	[["Runner's Fizz", Vector3(0.02, 1.468, -0.204), Vector2(0.50, 0.09), Color(0.55, 0.22, 0.04), 0.0]],
	[["Buddy\nJuice", Vector3(-0.10, 0.405, -0.289), Vector2(0.38, 0.36), Color(0.08, 0.30, 0.62), 0.0]],
	[["Double Shot", Vector3(0.02, 1.490, -0.192), Vector2(0.42, 0.11), Color(0.30, 0.12, 0.04), 0.0]],
	[["Ginger Boom", Vector3(0.10, 1.428, -0.316), Vector2(0.40, 0.09), Color(0.24, 0.06, 0.34), 0.0]],
	[["Third Hand\nTonic", Vector3(-0.056, 1.62, -0.326), Vector2(0.38, 0.22), Color(0.45, 0.04, 0.26), 0.0]], # (1.33.0, their own models: front picture + rays)
	[["Static Soda", Vector3(-0.083, 1.364, -0.276), Vector2(0.44, 0.11), Color(0.04, 0.24, 0.32), 0.0, Color(0.86, 0.87, 0.84), Vector2(0.5, 0.14)]], # (a blank card over the plate: Tripo wrote letters on it)
]


## Every drink has a machine of its own (assets/fps/drink_KEY.glb) that glows a little by itself, so it is found in the dark.
func _set_machine(n: Node3D, which: int) -> void:
	var c: Color = Perks.LIST[which][3]
	var m := _model("drink_" + Perks.key(which))
	n.add_child(m)
	if not _tins.has(which):
		_tins[which] = {}
	for mi: MeshInstance3D in m.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			var old := mi.mesh.surface_get_material(i) as BaseMaterial3D
			if not _tins[which].has(old): # (all machines of one kind share these, so they light up together)
				var mat := old.duplicate() as BaseMaterial3D
				mat.emission_enabled = true
				mat.emission = Color.BLACK
				mat.emission_operator = BaseMaterial3D.EMISSION_OP_ADD
				mat.emission_texture = mat.albedo_texture
				_tins[which][old] = mat
			mi.set_surface_override_material(i, _tins[which][old])
	var lamp := _lamp(Vector3(0, 1.25, -0.95), c.lightened(0.25), 1.4, 3.6)
	n.add_child(lamp)
	var fx := MachineFx.new()
	n.add_child(fx)
	fx.model = m
	fx.setup(Perks.key(which), c)
	_fx[_nodes.size()] = fx # (_build appends this thing's node right after)
	_lights.append([_tins[which].values(), GLOW, which, lamp, 1.4, fx])
	for s: Array in (PLATES[which] if which < PLATES.size() else []): # [what, where its middle is, how wide and high it may be, ink, tilt back in degrees, double line]
		_plate(n, s, str(Perks.LIST[which][2]))


## Writing on a machine's blank plate: [text ("price" = the price), its middle, how wide and high it may be, ink, degrees it leans back,
## and (1.33.0) maybe a card's colour and size to write on].
func _plate(n: Node3D, s: Array, price := "") -> void:
	var text := str(s[0])
	if text == "price":
		text = price
	var font := UiTheme.marker()
	var l := Label3D.new()
	l.text = text
	l.font = font
	l.font_size = 96
	l.line_spacing = -34.0
	var space: Vector2 = s[2]
	var lines := text.split("\n")
	var wide := 1.0
	for line in lines:
		wide = maxf(wide, font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, 96).x)
	l.pixel_size = minf(space.x / wide, space.y / (lines.size() * 100.0))
	l.modulate = s[3]
	l.outline_size = 0
	l.shaded = true
	l.double_sided = false
	l.rotation = Vector3(deg_to_rad(float(s[4])), PI, 0)
	l.position = s[1]
	l.visibility_range_end = 30.0
	n.add_child(l)
	if s.size() > 6 and s[5] is Color: # (1.33.0) [.., card colour, card size]: a blank card under the writing
		var card := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = s[6]
		card.mesh = q
		var m := StandardMaterial3D.new()
		m.albedo_color = s[5]
		m.roughness = 0.6
		card.material_override = m
		card.rotation = l.rotation
		card.position = (s[1] as Vector3) + Vector3(0, 0, 0.004)
		card.visibility_range_end = 30.0
		n.add_child(card)


func signs() -> Array:
	if power == 0 and _breaker != null and is_instance_valid(_breaker) and horde.wave >= 1: # (1.32.0) the way to the breaker
		return [{"at": _breaker.global_position + Vector3.UP * 0.9, "text": "Power", "color": Color(0.85, 0.62, 0.1), "letter": "!", "sub": "pull the breaker"}]
	return []


# ------------------------------------------------------------------ pictures

## --horde-look=DIR: a close picture of everything in the shop, the ways and the presents, then quits (a window, joined or hosting).
func _look_at_all(dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	await get_tree().create_timer(4.0).timeout
	var cam := Camera3D.new()
	cam.fov = 62.0
	add_child(cam)
	var game: Node = horde.fight.game
	if game.hud:
		game.hud.visible = false
	var spots: Array = []
	for i in _things.size():
		var t: Array = _things[i]
		var out := Basis(Vector3.UP, float(t[2])) * Vector3(0.45, 0.0, -1.0)
		spots.append(["%d_thing%d" % [i, t[0]], (t[1] as Vector3) + out * (1.5 if int(t[0]) < HordePlan.CRATE else 2.5) + Vector3.UP * (0.15 if int(t[0]) < HordePlan.CRATE else 1.65), (t[1] as Vector3) + Vector3.UP * (0.0 if int(t[0]) < HordePlan.CRATE else 0.9)])
	for i in _doors.size():
		if not (_doors[i] as Dictionary).is_empty():
			var x: Transform3D = ((_doors[i]["planks"] as Array)[0] as Array)[0]
			for s: float in [1.0]:
				spots.append(["door%d" % i, x.origin * Vector3(1, 0, 1) + Vector3.UP * (x.origin.y - 0.2 if x.origin.y > 1.0 else 1.3) + x.basis.z.normalized() * 2.4 * s, x.origin])
	var space := get_viewport().world_3d.direct_space_state
	for q: Array in spots:
		var eye: Vector3 = q[1]
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create((q[2] as Vector3) + Vector3.UP * 0.6, eye)) # (in a narrow corridor the wall is nearer)
		if not hit.is_empty():
			eye = (hit["position"] as Vector3).move_toward((q[2] as Vector3) + Vector3.UP * 0.6, 0.25)
		cam.look_at_from_position(eye, q[2])
		cam.make_current()
		for k in 12:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [dir, q[0]], 0.9)
	var at: Vector3 = game.local_player().global_position
	for k in GIFTS.size():
		_left_behind(900 + k, k, at + Vector3(k * 0.9 - 1.8, 0, 0))
	for k in 2:
		cam.look_at_from_position(at + Vector3(0, 1.5, 3.4), at + Vector3(0, 0.8, 0))
		cam.make_current()
		await get_tree().create_timer(0.7).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("%s/z_gifts%d.jpg" % [dir, k], 0.9)
	if _forge != null: # the forge at work on the carbine, from in front and up close (1.31.0)
		forge = PackedInt32Array([game.local_player().peer_id, maxi(Arsenal.called("carbine"), 0), 0])
		_forge_t = 0.0
		var t0 := Time.get_ticks_msec()
		for q: Array in [["in", 0.7, 2.6], ["hit", 2.02, 2.6], ["work", 3.4, 1.7], ["out", 6.3, 2.6], ["close", 6.8, 1.15]]:
			while Time.get_ticks_msec() - t0 < int(float(q[1]) * 1000.0):
				await get_tree().process_frame
			cam.look_at_from_position(_forge.to_global(Vector3(0.35 * float(q[2]) / 2.6, 0.85 + 0.25 * float(q[2]) / 2.6, -float(q[2]))), _forge.to_global(Vector3(0, 0.78, -0.2)))
			cam.make_current()
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg("%s/z_forge_%s.jpg" % [dir, q[0]], 0.9)
	get_tree().quit()


## Every screen (1.32.0): somebody pulled the breaker; the machines wake up.
@rpc("authority", "call_local", "reliable")
func _powered(who: String) -> void:
	var game: Node = horde.fight.game
	_show_power()
	if _breaker != null:
		Sfx.play_at(game, "breaker", _breaker.global_position, 0.0, 9.0)
	var noise := str(HordePlan.kit(game.map_id).get("power", {}).get("sound", "")) # (one of: generator) (Harbor: the generator cranks up)
	if noise != "" and _breaker != null:
		Sfx.play_at(game, noise, _breaker.global_position, 4.0, 40.0)
	Sfx.play_voice(game, "vo_zz_power", 0.8)
	if game.hud:
		game.hud.fight.banner("%s turned the power on" % who, UiTheme.FLUORO)
