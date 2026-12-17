class_name Horde
extends Node3D
## Zombies (1.30.0): everybody against the dead, wave after wave. The server moves them (no physics bodies: they walk the baked floor
## of HordePlan), counts waves, points, who is down and who gets up again; every screen draws them a moment late from small
## snapshots. The boards, guns, drinks and presents are in HordeShop, what practice bots do in HordeBot. A child of Firefight.

const STEP := 1.0 / 30.0
const SNAP := 1.0 / 15.0 # s between two snapshots...
const DELAY := 130 # ...and ms the screens are behind them
const BREAK := 10.0 # s between two rounds (1.35.1: was 8; the round's stings fill it)
const MOST := 24 # at once
const MOST_BIG := 28 # (1.32.0) at once for 5 to 8 friends
const EXFIL_WAVES := [10, 15, 20, 25] # (1.33.0: and 25) (1.32.0) after these the pickup comes, in an endless game...
const EXFIL_BREAK := 30.0 # ...the pause is at least this long, to get there...
const EXFIL_NEAR := 5.5 # ...everybody still standing has to be this near it when the pause ends...
const EXFIL_HOLD := 45.0 # ...and then hold out this long
const HELP_FADES := 0.35 # (1.32.0) of a whole help a second that fades away when the helper is pushed off: it no longer starts again at 0
const START_CASH := 500
const PISTOL_LEAST := 24 # rounds in the pocket for the pistol after each wave
const SYNCED := ["Fight/Horde:wave", "Fight/Horde:left", "Fight/Horde:rest", "Fight/Horde:boss", "Fight/Horde:laid",
	"Fight/Horde:way_out", "Fight/Horde:hold", "Fight/Horde:frenzy",
	"Fight/Horde/Shop:open", "Fight/Horde/Shop:insta", "Fight/Horde/Shop:twice", "Fight/Horde/Shop:box", "Fight/Horde/Shop:juice",
	"Fight/Horde/Shop:forge", "Fight/Horde/Shop:power", "Fight/Horde/Windows:planks", "Fight/Horde/Quest:state", "Fight/Horde/Quest:shields",
	"Fight/Horde/Shop:sale"]

enum {RISE, WALK, CLAW, SMASH, SCREAM, ROAR, CHARGE, LEAP, DIG, OUTSIDE, TEAR, CLIMB} # (1.33.0: the last three at a window)
const AWAY := [RISE, LEAP, DIG, OUTSIDE, TEAR, CLIMB] # off the walking floor

const HEAD := [Vector2(0.19, 1.55), Vector2(0.11, 1.45), Vector2(0.19, 1.55), Vector2(0.07, 1.40), Vector2(0.19, 1.54), Vector2(0.40, 2.06),
	# (1.33.0) the new maps' kinds, from their walking clips (head joint height and lean, plus half the head)
	Vector2(0.27, 1.55), Vector2(0.26, 1.52), Vector2(0.26, 1.47), Vector2(0.25, 1.54), Vector2(0.15, 2.19), Vector2(0.27, 1.53),
	Vector2(0.27, 1.56), Vector2(0.27, 1.55), Vector2(0.34, 1.56), Vector2(0.15, 2.15), Vector2(0.26, 1.52), Vector2(0.27, 1.55),
	Vector2(0.27, 1.53), Vector2(0.31, 1.56), Vector2(0.15, 2.19)] # forward, up (m), walking
const HEAD_LEGLESS := Vector2(0.62, 0.36) # (1.33.0) one that has lost its legs crawls on its hands
const WIDE := [0.32, 0.30, 0.32, 0.30, 0.32, 0.62, 0.32, 0.32, 0.30, 0.34, 0.62, 0.32, 0.32, 0.32, 0.32, 0.62, 0.32, 0.32, 0.32, 0.32, 0.62] # the room one takes
const CLAW_AT := 0.36 # s until the claws land
const SMASH_AT := 0.62
const CLAW_REACH := 1.15 # m from middle to middle where it strikes...
const CLAW_FAR := 1.65 # ...and still hits
const CHARGE_SPEED := 9.2
const LEAP_WAIT := 0.9 # s they stand below first
const DIG_WAIT := 2.6 # s, and when they cannot jump there either they dig themselves in and come out beside you

const BLEED := 30.0 # s on the floor until it is over (1.35.1: was 35)
const HELP := 3.2 # s to get somebody up...
const HELP_FAST := 1.6 # ...with Buddy Juice
const HELP_REACH := 1.9
const SELF := 7.0 # s until somebody who plays alone gets up by themselves

const HIT := 10 # points
const KILL := 60
const KILL_HEAD := 100
const KILL_BASH := 130
const HELPED := 100
const STATIC_NEAR := 3.0 # (1.33.0) m Static Soda's shock reaches
const VORTEX_PULL := 1.1 # (1.33.0) s the Tidebreaker's whirlpool drags them in before it bursts (the Maelstrom: longer, and twice)...
const VORTEX_REACH := 4.2 # ...from this far...
const VORTEX_SPEED := 4.5 # ...this fast (m/s)
const LANE := 0.85 # (1.33.0) m: how far beside its way one walks at most (Beast.lane), as a pack follows in the games this follows...
const LANE_FROM := 3.0 # ...until this close (then it goes for them) ...
const LANE_FULL := 7.0 # ...all of it from this far
const WRAP := 3.6 # (1.33.0) m: this close, one with another in front of it goes round to their open side (they surround)
const LOST_FAR := 30.0 # (1.33.0) m: one this far from everybody and seen by nobody comes in again by a window near them (was 46)
const SHATTER_NEAR := 3.0 # (1.33.0) m: a frozen one this near a breaking one breaks too (Absolute Zero)
## (1.35.1) The Classic rules (the standard on the maps made for Zombies) play as the games this follows: how many come in rounds 1
## to 9 for one to four players (later: CLASSIC_SOLO / CLASSIC_MORE a round squared), what a claw takes, how soon health comes back.
const PER_ROUND := [[6, 8, 13, 18, 24, 27, 28, 28, 29], [7, 9, 15, 21, 27, 31, 32, 33, 34], [9, 10, 18, 25, 32, 38, 40, 43, 45], [10, 12, 21, 29, 37, 45, 49, 52, 56]]
const CLASSIC_SOLO := 0.09
const CLASSIC_MORE := 0.18 # (times the others)
const CLASSIC_CLAWS := 50 # two of them and you are down (100 health)...
const CLASSIC_HEAL_WAIT := 2.4 # ...but it comes back soon
const CLASSIC_LANE := 0.22 # m beside its way at most: a crowd that trails you, not a pack that cuts you off
const CLASSIC_SLOW := 0.8 # a hit only makes one flinch
const CLASSIC_BOSS := 3.5 # a boss's health (on the 1.35 curve) for the guns' Classic damage (Horde.hit_scale)


class Beast:
	var id := 0
	var kind := 0
	var size := 1.0
	var hp := 100
	var most := 100
	var at := Vector3.ZERO
	var yaw := 0.0
	var go := Vector3.ZERO
	var pace := 2.0
	var state := RISE
	var t := 0.0 # s in it
	var prey := 0 # peer
	var path := PackedVector3Array()
	var leg := 0
	var think := 0.0
	var slow := 0.0
	var wild := 0.0
	var cool := 0.0
	var landed := false
	var way := Vector3.ZERO # of a charge; where a leap ends
	var off := Vector3.ZERO # where a leap began
	var long := 0.6 # s a leap takes
	var miss := 0.0 # s its way has not led to its prey
	var perch := 0.0 # s it stays up there, off the walking floor
	var skill_t := 6.0 # s until it screams or charges again
	var mark := Vector3.ZERO
	var mark_t := 0.0
	var stuck := 0
	var past: Array = [] # [ms, feet, yaw, how far out of the floor]
	var armour := 0 # (1.33.0) a boss's: most of a blow that misses the weak spot goes into it first
	var lost := 0 # (1.33.0) ZombieBody.Lost: what has come off
	var win := -1 # (1.33.0) the window it comes in by (HordeWindows)
	var frozen := 0.0 # (1.33.0) s it stands frozen (the Cryo-Blaster): no step, no blow
	var lane := 0.0 # (1.33.0) m to the side of the way it keeps while it follows someone far off: a crowd comes as a crowd, not in single file
	var brittle := false # (1.33.0) frozen by Absolute Zero (the Cryo-Blaster forged): when it breaks, the frozen ones beside it break too


class Seen:
	## One of them as this screen draws it.
	var id := 0
	var kind := 0
	var size := 1.0
	var at := Vector3.ZERO
	var yaw := 0.0
	var vel := Vector3.ZERO
	var wild := false
	var up := 1.0 # 0 = still in the floor
	var ms := 0
	var root: Node3D
	var body: ZombieBody
	var patch: Decal
	var owed := 0.0
	var foot := 0.0
	var legless := false # (1.33.0)


var _told := {} # (1.33.0) server: the wonder weapons' effects already written to the log once (tests look for them)
var _vortices: Array = [] # (1.33.0) server: the Tidebreaker's whirlpools [{at, t, blasts, better, by}]
var fight: Firefight
var shop: HordeShop
var windows: HordeWindows # (1.33.0) the new maps' windows
var quest: HordeQuest # (1.33.0) the new maps' power switch, quests, traps, buildable
var gloom: HordeGloom # (only where there is a picture)
var wave := 0 # synced
var left := 0 # synced: how many of this wave are still to be put down
var rest := 0 # synced: s until the next wave (0 = it is on)
var boss := 0 # synced: what is left of the big one, in percent
var way_out := 0 # synced (1.32.0): 1 = the pickup waits in this pause
var hold := 0 # synced (1.32.0): s still to hold out at the pickup (0 = no exfil)
var frenzy := false # synced (1.32.0): a wave of only runners and nurses
var laid := PackedInt32Array() # synced: who is down: [peer, s left, how far they are up (percent), who helps (their own id = by themselves)]

# --- server ---
var beasts := {} # id -> Beast
var _ids := 0
var _began := 1 # the wave they started with...
var _made_it := false # ...and they got through all they set out to
var _coming: Array = [] # the kinds still to climb out
var _next := 0.0
var _rest_t := 0.0
var _acc := 0.0
var _net := 0.0
var _down := {} # peer -> {"left", "share", "by", "own", "guns"}
var _second := {} # peer -> has got up alone once already
var _been := {} # peer -> was in this game
var _over_t := 0.0
var _quiet := 0.0 # s since the last one climbed out
var _areas := {} # areas one can get to
var _areas_t := 0.0
var _then: Array = [] # where they were for the shot that is being worked out: [id, feet, yaw, kind, size]
var _special_at := 0 # (1.33.0) the next special round...
var _boss_at := 0 # ...and the next boss

# --- every screen ---
var seen := {} # id -> Seen
var _snaps: Array = [] # [server ms, {id: [feet, yaw, flags, up]}]
var _ahead := 0.0 # server ms - our ms
var _groan_t := 2.0
var _few_t := 0.0 # s only one or two have been left
var _floor_for: Node = null
var _hold_t := 0.0
var _escaped := false
var _flare: Node3D # (every screen) the pickup's red flare


func _init() -> void:
	shop = HordeShop.new()
	shop.name = "Shop"
	shop.horde = self
	add_child(shop)
	windows = HordeWindows.new()
	windows.name = "Windows"
	windows.horde = self
	add_child(windows)
	quest = HordeQuest.new()
	quest.name = "Quest"
	quest.horde = self
	add_child(quest)
	if not OS.has_feature("dedicated_server") and DisplayServer.get_name() != "headless":
		gloom = HordeGloom.new()
		add_child(gloom)


func _on() -> bool:
	return fight != null and fight.game != null and fight.mode == PH.Mode.ZOMBIES


# ------------------------------------------------------------------ server: a game begins and ends

func begin() -> void:
	var game: Node = fight.game
	_clean()
	_began = maxi(int(Net.args.get("wave", game.rule("start"))), 1)
	wave = _began - 1
	var folks := _folks()
	_lay_floor()
	shop.begin()
	windows.begin()
	quest.begin()
	_special_at = randi_range(5, 7) # (1.33.0) the maps made for it: a special round every 4 to 6 waves, the first at 5 to 7...
	_boss_at = 8 if _special_at != 8 else 9 # ...and its boss from wave 8
	while _special_at < _began:
		_special_at += randi_range(4, 6)
	while _boss_at < _began:
		_boss_at += randi_range(5, 7)
	var space: PhysicsDirectSpaceState3D = game.get_world_3d().direct_space_state
	var spots := MapBuilder.spawn_spots(space, HordePlan.start(game.map_id) + Vector3.UP, maxi(folks.size(), 1), true)
	for i in folks.size():
		if Net.args.has("start-at"): # test hook: --start-at=x,y,z (feet), for example on top of a rack
			var v := str(Net.args["start-at"]).split_floats(",")
			spots[i] = Vector3(v[0], v[1] + 1.0, v[2])
		_enter(folks[i], spots[i], true)
	_rest_t = 1.5
	rest = 2
	game._set_phase(PH.Phase.HIDING, fight.ready_time())
	fight._call.rpc("vo_zz_start", "")


## How many waves they have seen (not the number on the wall: they may have begun further on).
func lasted() -> int:
	return maxi(wave - _began + 1, 0)


func stop() -> void:
	_clean()
	_drop_screen()
	shop.stop()
	windows.stop()
	quest.stop()


func _clean() -> void:
	_made_it = false
	_escaped = false
	way_out = 0
	hold = 0
	_hold_t = 0.0
	frenzy = false
	beasts.clear()
	_coming.clear()
	_down.clear()
	_second.clear()
	_rush.clear()
	_been.clear()
	_then.clear()
	_areas.clear()
	_areas_t = 0.0
	_over_t = 0.0
	_quiet = 0.0
	wave = 0
	left = 0
	rest = 0
	boss = 0
	laid = PackedInt32Array()


func _folks() -> Array:
	return fight.game.all_players().filter(func(p: Node) -> bool: return p.team == PH.Team.HUNTER)


func standing() -> Array:
	return fight.game.all_players().filter(func(p: Node) -> bool: return p.team == PH.Team.HUNTER and p.alive and not p.down)


## Into the game with a pistol.
func _enter(p: Node, at: Vector3, first := false) -> void:
	_been[p.peer_id] = true
	p.max_health = int(fight.game.rule("health"))
	p.perks = 0
	p.better = 0
	var gun := Arsenal.SMG if not first and wave >= 10 else -1 # (1.32.0) who comes back late gets more than a pea-shooter
	if first:
		p.cash = int(Net.args.get("cash", fight.game.rule("cash")))
		p.perks = int(Net.args.get("perks", 0)) # test hook: --perks=63 has had all six drinks
		if Perks.has(p.perks, Perks.TOUGH):
			p.max_health = roundi(p.max_health * PH.PERK_TOUGH)
		if Net.args.has("gun"): # test hook: --gun=raygun comes in with one (the names of Arsenal's sounds)
			gun = Arsenal.called(str(Net.args["gun"]))
	p.cash = maxi(p.cash, int(fight.game.rule("cash")))
	fight.give(p, gun, Arsenal.PISTOL)
	p.grenades_left = maxi(p.grenades_left, 2)
	fight.stand(p, at, MapBuilder.open_yaw(fight.game.get_world_3d().direct_space_state, at), first)


## Who joined, and who bled out, comes in.
func _come_in(everybody: bool) -> void:
	for p in fight.game.all_players():
		if p.away or p.team == PH.Team.PROP or (p.alive and p.team == PH.Team.HUNTER):
			continue
		var fresh: bool = p.team == PH.Team.NONE
		if not everybody and (not fresh or _been.has(p.peer_id)):
			continue
		if fresh:
			fight._equip(p, randi() % PropLibrary.HUNTER_MODELS.size())
			p.side = PH.RED
			p.cash = int(fight.game.rule("cash")) + (150 * wave if not classic() else mini(50 * wave, 500)) # (1.35.1: Classic, a little more than the start)
		_enter(p, _near_friends(p))
		print("[PH] horde: %s comes in" % p.display_name)


func _near_friends(p: Node) -> Vector3:
	var mates := standing().filter(func(q: Node) -> bool: return q != p)
	var best: Vector3 = HordePlan.start(fight.game.map_id) + Vector3.UP
	var home := best
	var worth := -INF
	for s: Array in _open_spots():
		var at: Vector3 = s[0]
		var w := randf() * 2.0
		if not mates.is_empty():
			var d := 99.0
			for q in mates:
				d = minf(d, at.distance_to(q.global_position))
			w -= absf(d - 4.0)
		else:
			w -= at.distance_to(home)
		for z: Beast in beasts.values():
			if z.at.distance_to(at) < 6.0:
				w -= 12.0
		if w > worth:
			worth = w
			best = at + Vector3.UP
	return best


# ------------------------------------------------------------------ the floor, and which parts of it are open

func _lay_floor() -> void:
	var game: Node = fight.game
	if game._map == null or _floor_for == game._map:
		return
	_floor_for = game._map
	var r := NavBook.lay(game._map, game.map_id)
	var nm := HordePlan.floor_of(game.map_id)
	if r != null and nm != null:
		r.navigation_mesh = nm


## The prop hunt floor again (the same map may be played on).
func _lift_floor() -> void:
	if _floor_for != null and is_instance_valid(_floor_for):
		var r := _floor_for.get_node_or_null("Nav") as NavigationRegion3D
		var nm := NavBook.load_mesh(fight.game.map_id)
		if r != null and nm != null:
			r.navigation_mesh = nm
	_floor_for = null


func _nav() -> RID:
	return get_world_3d().navigation_map


## [feet, area] of every place in an open area.
func _open_spots() -> Array:
	var nm := HordePlan.floor_of(fight.game.map_id)
	var out := []
	if nm == null:
		return out
	var areas: PackedInt32Array = nm.get_meta("areas")
	var feet: PackedVector3Array = nm.get_meta("spots")
	for i in feet.size():
		if _areas.has(areas[i]):
			out.append([feet[i], areas[i]])
	return out


func area_at(at: Vector3) -> int:
	var nm := HordePlan.floor_of(fight.game.map_id)
	if nm == null:
		return -1
	var best := 5.0
	var found := -1
	var areas: PackedInt32Array = nm.get_meta("areas")
	var feet: PackedVector3Array = nm.get_meta("spots")
	for i in feet.size():
		var d := Vector2(feet[i].x - at.x, feet[i].z - at.z).length() + absf(feet[i].y - at.y) * 1.5 # (they may stand on a rack)
		if d < best:
			best = d
			found = areas[i]
	return found


func _look_at_areas() -> void:
	_areas.clear()
	for a: int in shop.open_areas():
		_areas[a] = true
	for p in standing(): # (somebody got somewhere no boards were opened for: there they come out of the floor too)
		var a := area_at(p.global_position)
		if a >= 0:
			_areas[a] = true


# ------------------------------------------------------------------ server: the waves

func _count(n: int) -> int:
	var many := _folks().size()
	var share := float(fight.game.rule("many")) / 100.0
	if classic():
		return maxi(roundi(classic_count(n, many) * share), 3)
	return maxi(roundi(clampi(roundi((5.0 + 2.6 * n) * (1.0 + 0.55 * (many - 1))), 5, 70 if many <= 4 else 110) * share), 3) # (1.32.0: 110 for 5 to 8)


static func health_in(n: int) -> int:
	return roundi(90.0 + 45.0 * (n - 1)) if n <= 9 else roundi(450.0 * pow(1.09, n - 9))


## (1.35.1) Classic: 150 in round 1, 100 more each round up to 950 in round 9, then a tenth more each round.
static func health_classic(n: int) -> int:
	return 150 + 100 * (maxi(n, 1) - 1) if n <= 9 else roundi(950.0 * pow(1.1, n - 9))


## (1.35.1) Classic: how many come in a round. Five to eight go on from the numbers of four by the same rule; the most there ever is
## stays what it was for them.
static func classic_count(n: int, many: int) -> int:
	many = clampi(many, 1, 8)
	n = maxi(n, 1)
	if n <= 9:
		var four: int = PER_ROUND[3][n - 1]
		if many <= 4:
			return PER_ROUND[many - 1][n - 1]
		return mini(four + (many - 4) * (four - int(PER_ROUND[2][n - 1])), 110)
	if many == 1:
		return 24 + floori(CLASSIC_SOLO * n * n)
	return mini(24 + floori((many - 1) * CLASSIC_MORE * n * n), 110 if many > 4 else 1000)


## (1.35.1) The Classic rules: the standard, on the maps made for Zombies (the six first maps and "Modern" play by the rules of 1.33 to
## 1.35). Every screen knows (the rules are synced).
func classic() -> bool:
	return int(fight.game.rule("style")) == 0 and not HordePlan.kit(fight.game.map_id).is_empty()


## (1.35.1) Classic: what a shot does to the dead, as a share of what the gun does to people, so that it takes about as many shots as
## in the games this follows (the pistol 5 to the body or 2 to the head in round 1, a wall gun about 4 times what the pistol does).
## 1.0 = as before.
static func hit_scale(gun: int, head: bool) -> float:
	var k: float = float(CLASSIC_HITS.get(gun, 1.0))
	if head and gun >= 0 and gun < Arsenal.COUNT and not Arsenal.wonder(gun) and gun != Arsenal.RAYGUN: # (a head shot is worth it)
		k *= maxf(1.0, 2.5 / float(Arsenal.of(gun)["head"]))
	return k


const CLASSIC_HITS := {Arsenal.PISTOL: 1.0, Arsenal.MPISTOL: 3.0, Arsenal.SMG: 4.5, Arsenal.PDW: 4.7, Arsenal.CARBINE: 4.5, Arsenal.BULLPUP: 4.8,
	Arsenal.AK: 4.0, Arsenal.BATTLE: 3.1, Arsenal.LMG: 3.9, Arsenal.MARKSMAN: 3.5, Arsenal.SNIPER: 5.0, Arsenal.MAGNUM: 3.0, Arsenal.CANNON: 3.0,
	Arsenal.SHOTGUN: 6.0, Arsenal.AUTOSHOT: 5.0, Arsenal.DOUBLE: 6.0, Arsenal.RAYGUN: 1.25, Arsenal.COIL: 2.2, Arsenal.CRYO: 2.2, Arsenal.TIDE: 2.2}


## ...as hard as they want it.
func _tough() -> int:
	return maxi(roundi((health_classic(wave) if classic() else health_in(wave)) * MatchRules.LEVEL_HEALTH[int(fight.game.rule("level"))]), 1)


## What a blow takes.
func _claws(n: float) -> int:
	return roundi(n * MatchRules.LEVEL_CLAWS[int(fight.game.rule("level"))])


func _start_wave() -> void:
	wave += 1
	rest = 0
	var n := _count(wave)
	var big: bool = wave % 5 == 0 and bool(fight.game.rule("brutes"))
	frenzy = wave >= 3 and wave % 5 == 3 # (1.32.0) 3, 8, 13...: only the fast ones, and the last one leaves full ammo
	var k := HordePlan.kit(fight.game.map_id)
	if not k.is_empty(): # (1.33.0) the maps made for it: their own dead, their special round, their boss
		frenzy = wave == _special_at
		if frenzy:
			_special_at += randi_range(4, 6)
		big = not frenzy and wave >= _boss_at and bool(fight.game.rule("brutes"))
		if big:
			_boss_at = wave + randi_range(5, 7)
			if _boss_at == _special_at:
				_boss_at += 1
	if big:
		n = roundi(n * 0.65)
	if frenzy:
		n = roundi(n * 0.8)
	_coming.clear()
	for i in n:
		var r := randf()
		var kind := randi() % 3
		if not k.is_empty():
			_coming.append(int(k["special"]) if frenzy else int(k["zombies"][randi() % (k["zombies"] as Array).size()]))
			continue
		if frenzy:
			kind = ZombieBody.K.NURSE if r < 0.3 else ZombieBody.K.RUNNER
		elif wave >= 4 and r < minf(0.06 + 0.02 * wave, 0.26):
			kind = ZombieBody.K.RUNNER
		elif wave >= 4 and r > 1.0 - minf(0.03 + 0.006 * wave, 0.10):
			kind = ZombieBody.K.NURSE
		_coming.append(kind)
	if big:
		var many := 1 + int(wave >= 15) + int(wave >= 25) if k.is_empty() else 1 + int(wave >= 20) + int(wave >= 32) # (1.33.0: later, two at once)
		for i in many:
			_coming.insert(mini(2 + i * 6, _coming.size()), ZombieBody.K.BRUTE if k.is_empty() else int(k["boss"]))
	left = _coming.size()
	_next = 0.5
	_quiet = 0.0
	shop.wave_begins()
	windows.wave_begins()
	print("[PH] horde: wave %d, %d of them%s, %d health" % [wave, left, " and a big one" if big else " in a frenzy" if frenzy else "", _tough()])
	_wave_on.rpc(wave, big)
	if frenzy:
		_frenzy_on.rpc(wave)


func _end_wave() -> void:
	_rest_t = float(fight.game.rule("rest"))
	rest = ceili(_rest_t)
	boss = 0
	for p in _folks():
		if p.alive:
			p.grenades_left = mini(p.grenades_left + 2, 4)
			_pistol_rounds(p)
			if not classic(): # (1.35.1: no points for a round in Classic)
				_pay(p, 50)
	if int(fight.game.rule("last")) > 0 and lasted() >= int(fight.game.rule("last")):
		_made_it = true
		fight.finish(PH.RED, 0)
		return
	_wave_off.rpc()
	_come_in(true)
	if wave in EXFIL_WAVES and int(fight.game.rule("last")) == 0 and not standing().is_empty() and (not classic() or bool(fight.game.rule("exfil"))): # (1.32.0) a way out, if they want it (1.35.1: in Classic only by the rule)
		way_out = 1
		_rest_t = maxf(_rest_t, EXFIL_BREAK)
		rest = ceili(_rest_t)
		_exfil_open.rpc()
		print("[PH] horde: the pickup waits after wave %d" % wave)
	print("[PH] horde: wave %d is over; %s" % [wave, ", ".join(_folks().map(func(p: Node) -> String: return "%s %d kills %d points" % [p.display_name, p.finds, p.score]))])


## Nobody is left with nothing: the pistol always has a few rounds when a wave is over or somebody is back on their feet.
func _pistol_rounds(p: Node) -> void:
	if p.down or p.slot_of(Arsenal.PISTOL) < 0 or p.reloading:
		return
	p.set_rounds(Arsenal.PISTOL, maxi(p.mag_of(Arsenal.PISTOL), p.mag_full(Arsenal.PISTOL)), maxi(p.spare_of(Arsenal.PISTOL), PISTOL_LEAST))


func tick(delta: float) -> void:
	_lay_floor()
	_areas_t -= delta
	if _areas_t <= 0.0:
		_areas_t = 1.0
		_look_at_areas()
		_come_in(false)
	_lying(delta)
	_slides(delta)
	shop.tick(delta)
	if not HordePlan.kit(fight.game.map_id).is_empty():
		quest.tick(delta)
	if HordePlan.windowed(fight.game.map_id):
		windows.tick(delta)
	if rest > 0:
		_rest_t -= delta
		rest = maxi(ceili(_rest_t), 0)
		if rest == 0 and way_out == 1 and _all_at_pickup():
			_begin_hold()
		elif rest == 0:
			way_out = 0
			_start_wave()
	elif hold > 0:
		_holding(delta)
	else:
		_spawn(delta)
		if beasts.is_empty() and _coming.is_empty():
			_end_wave()
	_acc = minf(_acc + delta, STEP * 4.0)
	while _acc >= STEP:
		_acc -= STEP
		_move(STEP)
	_net -= delta
	if _net <= 0.0:
		_net = SNAP
		_send()
	if Net.args.has("horde-trace") and Engine.get_physics_frames() % 300 < 1:
		_tell()
	if standing().is_empty() and not _down.values().any(func(d: Dictionary) -> bool: return d["own"]):
		_over_t += delta
		if _over_t > 2.2:
			fight.finish(0, 0)
	else:
		_over_t = 0.0


## --horde-trace, server: where they all are and what they are after.
func _tell() -> void:
	var list := beasts.values().map(func(z: Beast) -> String:
		var p: Node = fight.game.get_player(z.prey) if z.prey != 0 else null
		return "%s st%d %s%s" % [z.at.snapped(Vector3.ONE * 0.1), z.state, "-> %.0f m" % z.at.distance_to(p.global_position) if p != null else "no prey", " stuck%d" % z.stuck if z.stuck > 0 else ""])
	print("[PH] horde: %d left, %d to come, next in %.1f: %s" % [left, _coming.size(), _next, "; ".join(list)])
	print("[PH] horde: people %s" % [_folks().map(func(p: Node) -> Array: return [p.display_name, p.global_position.snapped(Vector3.ONE * 0.1), p.alive, p.down, p.health, p.rounds_left()])])


func _spawn(delta: float) -> void:
	_quiet += delta
	_next -= delta
	var many := maxi(_folks().size(), 1)
	var bo := classic()
	var most := MOST if many <= 4 else MOST_BIG
	if _coming.is_empty() or _next > 0.0 or beasts.size() >= (most if bo else mini(most, 7 + 4 * many + wave)): # (1.35.1: Classic, all of them from round 1)
		return
	if bo: # (1.35.1) as in the games this follows: 2 s, a twentieth less each round, never under 0.1 s, the same for any number of players
		_next = maxf(0.1, 2.0 * pow(0.95, wave - 1)) * randf_range(0.85, 1.15) * (0.6 if frenzy or hold > 0 or quest.defending() else 1.0)
	else:
		_next = maxf(0.28, 2.0 - 0.12 * wave) / sqrt(many) * randf_range(0.7, 1.3) * (0.6 if frenzy or hold > 0 or quest.defending() else 1.0)
	if HordePlan.windowed(fight.game.map_id): # (1.33.0) from outside, through a window
		var people := standing() if not standing().is_empty() else _folks()
		var w := windows.pick(_areas, people)
		if w < 0:
			_next = 0.4
			return
		_quiet = 0.0
		var z := _add(_coming.pop_front(), windows.source(w))
		z.win = w
		z.state = OUTSIDE
		z.t = 0.0
		var inward: Vector3 = windows.frame(w)[1]
		z.yaw = atan2(-inward.x, -inward.z)
		return
	var at := _hole()
	if at == Vector3.INF:
		_next = 0.4
		return
	_quiet = 0.0
	_add(_coming.pop_front(), at)


## Where the next one climbs out: not under anybody's feet, not too far off.
func _hole() -> Vector3:
	var people := standing()
	if people.is_empty():
		people = _folks()
	if people.is_empty():
		return Vector3.INF
	var who: Vector3 = people[randi() % people.size()].global_position
	var space: PhysicsDirectSpaceState3D = fight.game.get_world_3d().direct_space_state
	var best := Vector3.INF
	var worth := -INF
	for s: Array in _open_spots():
		var at: Vector3 = s[0]
		var near := 99.0
		for p in people:
			near = minf(near, at.distance_to(p.global_position))
		if near < 6.0 or near > 42.0:
			continue
		var w := randf() * 9.0 - absf(at.distance_to(who) - 14.0) * 0.45 - (12.0 if near < 8.5 else 0.0)
		for z: Beast in beasts.values():
			if z.at.distance_to(at) < 1.6:
				w -= 20.0
		if w <= worth:
			continue
		if near < 14.0: # (in plain sight only from further away)
			for p in people:
				if space.intersect_ray(PhysicsRayQueryParameters3D.create(p.global_position + Vector3.UP * 1.5, at + Vector3.UP, PH.LAYER_WORLD)).is_empty():
					w -= 7.0
					break
		if w > worth:
			worth = w
			best = at
	return best


func _add(kind: int, at: Vector3) -> Beast:
	var z := Beast.new()
	_ids = _ids % 60000 + 1
	z.id = _ids
	z.kind = kind
	var lane := CLASSIC_LANE if classic() else LANE
	z.lane = randf_range(-lane, lane) if not ZombieBody.is_boss(kind) else 0.0
	z.size = ZombieBody.size_of(kind, z.id)
	var hp := _tough()
	match kind:
		ZombieBody.K.RUNNER:
			hp = roundi(hp * 0.65)
		ZombieBody.K.NURSE:
			hp = roundi(hp * 1.2)
		ZombieBody.K.BRUTE:
			hp = roundi((900.0 + hp * 4.0) * (0.55 + 0.45 * _folks().size()))
			boss = 100
	if ZombieBody.ROLE[kind] == ZombieBody.Role.SPECIAL: # (1.33.0) quick and few hits
		hp = roundi(hp * 0.6)
	elif ZombieBody.is_boss(kind) and kind != ZombieBody.K.BRUTE: # (1.33.0) a map's boss: armour first, the weak spot always
		if classic(): # (1.35.1) on the curve it had: the guns do more to the dead in Classic
			hp = roundi(health_in(wave) * MatchRules.LEVEL_HEALTH[int(fight.game.rule("level"))])
		hp = roundi((1400.0 + hp * 5.0) * (0.55 + 0.45 * _folks().size()) * (1.0 + 0.04 * maxi(wave - 8, 0)) * (CLASSIC_BOSS if classic() else 1.0))
		z.armour = roundi(hp * 0.4)
		boss = 100
	z.hp = hp
	z.most = hp
	z.pace = _pace_of(kind) * MatchRules.PACE[int(fight.game.rule("pace"))]
	z.at = at
	z.mark = at
	z.yaw = randf() * TAU
	beasts[z.id] = z
	return z


## (1.35.1) The players walk 5 m/s now, not 5.4 (Gunner.old_moves): the dead go as much slower, so a crowd keeps the same
## distance; in Classic a sprinting one is just slower than a walk with a light gun.
func _pace_of(kind: int) -> float:
	var v := _pace_pick(kind)
	return v if ZombieBody.is_boss(kind) else v * PH.OLD_WALK / PH.FIGHT_WALK


func _pace_pick(kind: int) -> float:
	if kind == ZombieBody.K.RUNNER:
		return randf_range(6.3, 6.9)
	if kind == ZombieBody.K.WRETCH:
		return randf_range(4.6, 5.2)
	if ZombieBody.ROLE[kind] == ZombieBody.Role.SPECIAL:
		return randf_range(5.6, 6.4)
	if ZombieBody.is_boss(kind):
		return 2.7
	if classic(): # (1.35.1) round 1 walks; from round 2 some run, from round 5 or 6 some sprint, and by round 9 or so all of them
		var roll := randf_range(wave * 8.0, wave * 8.0 + 35.0) if wave > 1 else 0.0
		return randf_range(1.7, 2.3) if roll < 35.0 else randf_range(3.3, 4.3) if roll < 70.0 else randf_range(4.85, 5.5)
	var r := randf()
	if r < clampf((wave - 5) / 9.0, 0.0, 0.8):
		return randf_range(5.0, 5.9)
	if r < clampf((wave - 1) / 4.0, 0.0, 1.0):
		return randf_range(3.3, 4.3)
	return randf_range(1.7, 2.3)


# ------------------------------------------------------------------ server: how they move

func _move(dt: float) -> void:
	var nav := _nav()
	var space: PhysicsDirectSpaceState3D = fight.game.get_world_3d().direct_space_state
	var people := standing()
	var now := Time.get_ticks_msec()
	var all := beasts.values()
	for z: Beast in all:
		_live(z, dt, nav, space, people)
	if not _vortices.is_empty():
		_pull(dt, nav)
	for i in all.size(): # they do not stand in each other
		var a: Beast = all[i]
		if a.state in AWAY or a.perch > 0.0:
			continue
		for j in range(i + 1, all.size()):
			var b: Beast = all[j]
			var d := Vector2(b.at.x - a.at.x, b.at.z - a.at.z)
			var room: float = WIDE[a.kind] + WIDE[b.kind]
			var far := d.length()
			if far >= room or b.state in AWAY or b.perch > 0.0 or absf(a.at.y - b.at.y) > 1.5:
				continue
			d = d / far if far > 0.01 else Vector2.RIGHT.rotated(a.id)
			var push := (room - far) * 0.5
			if not ZombieBody.is_boss(a.kind):
				a.at -= Vector3(d.x, 0, d.y) * push
			if not ZombieBody.is_boss(b.kind):
				b.at += Vector3(d.x, 0, d.y) * push
	for z: Beast in all:
		if z.state not in AWAY and z.perch <= 0.0:
			var on := NavigationServer3D.map_get_closest_point(nav, z.at)
			var off := Vector2(z.at.x - on.x, z.at.z - on.z)
			var slack := 0.42 if shop.at_gap(z.at) else 0.03
			if off.length() > 0.05:
				var gap := HordePlan.in_gap(fight.game.map_id, z.at)
				if gap != Vector3.INF and Vector2(z.at.x - gap.x, z.at.z - gap.z).length() < off.length(): # (squeezing through)
					on = gap
					off = Vector2(z.at.x - gap.x, z.at.z - gap.z)
					slack = 0.1
			if off.length() > slack:
				off = off.normalized() * slack
				z.at = Vector3(on.x + off.x, z.at.y, on.z + off.y)
			var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(z.at.x, maxf(z.at.y, on.y) + 0.7, z.at.z), Vector3(z.at.x, on.y - 0.9, z.at.z), PH.LAYER_WORLD))
			var floor_y: float = on.y
			if not hit.is_empty() and absf((hit["position"] as Vector3).y - on.y) < 0.6:
				floor_y = (hit["position"] as Vector3).y
			z.at.y = lerpf(z.at.y, floor_y, 1.0 - exp(-dt * 16.0)) if absf(z.at.y - floor_y) < 1.2 else floor_y
		z.past.append([now, z.at, z.yaw, _out_by(z)])
		while z.past.size() > 22:
			z.past.pop_front()


func _turn(z: Beast, to: Vector3, dt: float, fast := 8.0) -> void:
	if Vector2(to.x, to.z).length() > 0.05:
		z.yaw = lerp_angle(z.yaw, atan2(-to.x, -to.z), 1.0 - exp(-dt * fast))


## How far out of the floor it is, 0..1.
static func _out_by(z: Beast) -> float:
	if z.state == RISE:
		return clampf(z.t / ZombieBody.RISE, 0.0, 1.0)
	return 1.0 - clampf(z.t / ZombieBody.SINK, 0.0, 1.0) if z.state == DIG else 1.0


func _turn_to(z: Beast, state: int) -> void:
	z.state = state
	z.t = 0.0
	z.landed = false


func _prey(z: Beast, people: Array) -> Node:
	var best: Node = null
	var worth := INF
	for p in people:
		var to: Vector3 = p.global_position - z.at
		var d := Vector2(to.x, to.z).length() + absf(to.y) * 3.0 - (4.0 if p.peer_id == z.prey else 0.0)
		if d < worth:
			worth = d
			best = p
	return best


func _live(z: Beast, dt: float, nav: RID, space: PhysicsDirectSpaceState3D, people: Array) -> void:
	z.t += dt
	z.slow = maxf(z.slow - dt, 0.0)
	z.wild = maxf(z.wild - dt, 0.0)
	z.cool = maxf(z.cool - dt, 0.0)
	z.perch = maxf(z.perch - dt, 0.0)
	z.skill_t = maxf(z.skill_t - dt, 0.0)
	if z.frozen > 0.0:
		z.frozen -= dt
		return
	if z.state in [OUTSIDE, TEAR, CLIMB] and windows.live(z, dt, people): # (1.33.0) out there, at a window, climbing in
		return
	var p: Node = fight.game.get_player(z.prey)
	if p != null and (not p.alive or p.down):
		p = null
	var to := Vector3.ZERO
	var flat := 99.0
	if p != null:
		to = p.global_position - z.at
		flat = Vector2(to.x, to.z).length()
	var speed := 0.0
	match z.state:
		RISE:
			if z.t >= ZombieBody.RISE * 0.94:
				_turn_to(z, WALK)
			return
		DIG:
			if z.t >= ZombieBody.SINK:
				_come_up(z)
			return
		CLAW:
			_turn(z, to, dt, 9.0)
			speed = _speed(z) * 0.55 if flat > float(WIDE[z.kind]) + 0.55 else 0.0
			if not z.landed and z.t >= CLAW_AT:
				z.landed = true
				if p != null and flat < CLAW_FAR and to.y < 2.2 and to.y > -1.3 and _free_way(space, z, p):
					var dmg := (CLASSIC_CLAWS if classic() else 35) if z.kind != ZombieBody.K.RUNNER else 24 # (1.35.1: Classic, two claws)
					dmg = quest.shield_takes(p, z.at, dmg) # (1.33.0) a shield on the back takes what comes from behind
					if dmg > 0:
						fight.hurt(p, null, _claws(dmg), {"dir": to.normalized(), "how": "claw", "gun": -1})
			if z.t >= ZombieBody.CLAW:
				_turn_to(z, WALK)
				z.cool = randf_range(0.15, 0.45)
		SMASH:
			_turn(z, to, dt, 3.0 if z.t < SMASH_AT else 0.0)
			if not z.landed and z.t >= SMASH_AT:
				z.landed = true
				_smash(z, people)
			if z.t >= ZombieBody.SMASH:
				_turn_to(z, WALK)
				z.cool = 0.7
		SCREAM:
			_turn(z, to, dt, 5.0)
			if not z.landed and z.t >= 0.45:
				z.landed = true
				for q: Beast in beasts.values():
					if q.at.distance_to(z.at) < 13.0 and not ZombieBody.is_boss(q.kind):
						q.wild = 6.0
			if z.t >= ZombieBody.SCREAM:
				_turn_to(z, WALK)
		ROAR:
			_turn(z, to, dt, 6.0)
			if z.t >= 1.15:
				_turn_to(z, CHARGE)
				z.way = Vector3(to.x, 0, to.z).normalized() if p != null else Basis(Vector3.UP, z.yaw) * Vector3.FORWARD
		CHARGE:
			_charge(z, dt, nav, people, to, flat)
			return
		LEAP:
			_fly(z, people)
			return
		WALK:
			z.think -= dt
			if z.think <= 0.0:
				z.think = randf_range(0.22, 0.4) if flat < 9.0 else randf_range(0.5, 0.9)
				var long := z.think
				p = _prey(z, people)
				z.prey = p.peer_id if p != null else 0
				if p != null:
					to = p.global_position - z.at
					flat = Vector2(to.x, to.z).length()
					z.path = NavigationServer3D.map_get_path(nav, z.at, p.global_position, true)
					z.leg = 1
					z.miss = z.miss + long if _out_of_reach(z, p) else 0.0
					if z.miss > LEAP_WAIT and _leap(z, p, to, flat, space):
						return
					if z.miss > DIG_WAIT and _dig(z, p, space):
						return
				elif z.path.is_empty() or z.leg >= z.path.size(): # nobody is on their feet: it wanders off
					z.path = NavigationServer3D.map_get_path(nav, z.at, z.at + Vector3(randf_range(-9, 9), 0, randf_range(-9, 9)), true)
					z.leg = 1
			if p != null and _strike(z, p, to, flat, space):
				return
			speed = _speed(z) if z.perch <= 0.0 else 0.0
			if z.perch > 0.0 and p != null and flat < 1.7 and absf(to.y) < 1.0 and z.go.length() < 2.0:
				z.perch = maxf(z.perch, 0.5)
			elif z.perch > 0.0 and z.perch < 0.2: # (nobody here any more: down again)
				_turn_to(z, LEAP)
				z.off = z.at
				z.way = NavigationServer3D.map_get_closest_point(nav, Vector3(z.at.x, (p.global_position.y if p != null else z.at.y - 1.5), z.at.z))
				z.long = 0.5
				z.perch = 0.0
				_act.rpc(z.id, LEAP, 0)
				return
			if p == null:
				speed = minf(speed, 1.6)
			elif flat < float(WIDE[z.kind]) + 0.55 and absf(to.y) < 1.4: # (not into them)
				speed = 0.0
	# along the path, each a little to its own side of it (1.33.0: the pack stays a pack; near a wall the floor's edge takes the side away)
	var dir := Vector3.ZERO
	var spread := clampf((flat - LANE_FROM) / (LANE_FULL - LANE_FROM), 0.0, 1.0) if p != null and z.state == WALK else 0.0
	while z.leg < z.path.size() and Vector2(z.path[z.leg].x - z.at.x, z.path[z.leg].z - z.at.z).length() < 0.3 + (absf(z.lane) * spread if z.leg == z.path.size() - 1 else 0.0):
		z.leg += 1
	if z.leg < z.path.size():
		var aim := z.path[z.leg]
		var way := Vector3(aim.x - z.at.x, 0, aim.z - z.at.z)
		if z.leg < z.path.size() - 1: # (a corner or a doorway ahead: they close up to go round it or through, as they do there)
			spread *= clampf((way.length() - 1.2) / 2.5, 0.0, 1.0)
		if spread > 0.0 and way.length() > 0.5:
			aim = NavigationServer3D.map_get_closest_point(nav, aim + way.normalized().cross(Vector3.UP) * z.lane * spread)
		dir = aim - z.at
	elif p != null and flat < 3.0:
		dir = to
	dir.y = 0.0
	dir = dir.normalized()
	if p != null and z.state == WALK and flat < WRAP and flat > float(WIDE[z.kind]) + 0.6 and not ZombieBody.is_boss(z.kind) and not classic(): # (1.35.1: Classic, they trail you)
		dir = _wrap(z, dir, to, flat)
	if z.state == WALK:
		_turn(z, dir if flat > 1.8 or p == null else to, dt, 7.0)
	z.go = z.go.move_toward(dir * speed, (16.0 if not ZombieBody.is_boss(z.kind) else 9.0) * dt)
	z.at += z.go * dt
	_not_stuck(z, dt, p, flat)


## The big one runs straight on until something stops it.
func _charge(z: Beast, dt: float, nav: RID, people: Array, to: Vector3, flat: float) -> void:
	if flat > 2.5 and flat < 90.0:
		z.way = (z.way + Vector3(to.x, 0, to.z).normalized() * dt * 0.7).normalized()
	_turn(z, z.way, dt, 12.0)
	z.go = z.go.move_toward(z.way * CHARGE_SPEED, 30.0 * dt)
	var was := z.at
	z.at += z.go * dt
	var on := NavigationServer3D.map_get_closest_point(nav, z.at)
	var wall := Vector2(on.x - z.at.x, on.z - z.at.z).length() > 0.25 and not shop.at_gap(z.at)
	for q in people:
		var d: Vector3 = q.global_position - z.at
		if not z.landed and Vector2(d.x, d.z).length() < 1.5 and absf(d.y) < 2.0:
			z.landed = true
			fight.hurt(q, null, _claws(55), {"dir": z.way, "how": "claw", "gun": -1})
			_shoved.rpc_id(q.peer_id, (z.way + Vector3(d.x, 0, d.z).normalized() * 0.6).normalized() * 13.0)
	if not wall and not z.landed and z.t <= 1.7:
		return
	if wall:
		z.at = was
		_landed.rpc(z.at + z.way * 0.8, false)
	z.go = Vector3.ZERO
	_turn_to(z, WALK)
	z.cool = 1.6 if wall else 0.9
	z.skill_t = randf_range(6.0, 10.0)


func _speed(z: Beast) -> float:
	var v := z.pace
	if z.wild > 0.0:
		v = maxf(v * 1.35, 5.6)
	elif beasts.size() <= 3 and _coming.is_empty() and _quiet > 18.0: # (the last ones do not keep everybody waiting)
		v = maxf(v, 4.4)
	if z.slow > 0.0:
		v *= CLASSIC_SLOW if classic() else 0.45
	return v


func _free_way(space: PhysicsDirectSpaceState3D, z: Beast, p: Node) -> bool:
	return space.intersect_ray(PhysicsRayQueryParameters3D.create(z.at + Vector3.UP * 1.1, p.global_position + Vector3.UP * (1.0 if not p.crouching else 0.6), PH.LAYER_WORLD)).is_empty()


## Does it do something to whoever is in front of it?
func _strike(z: Beast, p: Node, to: Vector3, flat: float, space: PhysicsDirectSpaceState3D) -> bool:
	if z.cool > 0.0 or to.y > 2.2 or to.y < -1.3:
		return false
	if ZombieBody.is_boss(z.kind):
		if flat < 2.1 and _free_way(space, z, p):
			_turn_to(z, SMASH)
			z.go = Vector3.ZERO
			_act.rpc(z.id, SMASH, 0)
			return true
		if flat > 5.0 and flat < 15.0 and z.skill_t <= 0.0 and absf(to.y) < 0.8 and _free_way(space, z, p) and _flat_way(z, p):
			_turn_to(z, ROAR)
			z.go = Vector3.ZERO
			_act.rpc(z.id, ROAR, 0)
			return true
		return false
	if z.kind == ZombieBody.K.NURSE and z.skill_t <= 0.0 and flat < 15.0 and flat > 2.5 and _free_way(space, z, p):
		z.skill_t = randf_range(10.0, 14.0)
		_turn_to(z, SCREAM)
		z.go = Vector3.ZERO
		_act.rpc(z.id, SCREAM, 0)
		return true
	if flat < CLAW_REACH + (0.35 if z.go.length() > 3.0 else 0.0) and _free_way(space, z, p):
		_turn_to(z, CLAW)
		_act.rpc(z.id, CLAW, randi() % 2)
		return true
	return false


## Somebody stands where no way leads: on a rack, a table, behind a counter.
func _out_of_reach(z: Beast, p: Node) -> bool:
	if z.path.is_empty():
		return true
	var end := z.path[-1]
	var gap: Vector3 = p.global_position - end
	if Vector2(gap.x, gap.z).length() > 1.05 or gap.y > 1.7 or gap.y < -1.5:
		return true
	return not fight.game.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(end + Vector3.UP * 1.1,
		p.global_position + Vector3.UP * (1.0 if not p.crouching else 0.6), PH.LAYER_WORLD)).is_empty() # (on the other side of a wall)


## Then it jumps up there (or down again).
func _leap(z: Beast, p: Node, to: Vector3, flat: float, space: PhysicsDirectSpaceState3D) -> bool:
	var bo := classic() # (1.35.1) Classic: no leaps across a room, only up onto what somebody stands on
	if flat > (HordePlan.CLIMB_FAR if bo else HordePlan.LEAP_FAR) or to.y > (HordePlan.CLIMB_HIGH if bo else HordePlan.LEAP_HIGH) or z.slow > 0.0:
		return false
	var feet: Vector3 = p.global_position
	if _at_them(z, feet) >= 3:
		return false
	if not HordePlan.way_up(space, z.at, feet):
		return false
	var best := feet
	for k in 5: # next to them, where there is something to stand on
		var side := Vector3(-to.x, 0, -to.z).normalized().rotated(Vector3.UP, [0.0, 0.7, -0.7, 1.6, -1.6][k]) * 0.85
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(feet + side + Vector3.UP * 1.2, feet + side + Vector3.DOWN * 0.7, PH.LAYER_WORLD))
		if not hit.is_empty() and (hit["position"] as Vector3).y < feet.y + 0.7:
			best = hit["position"]
			break
	z.way = best
	z.off = z.at
	z.long = 0.5 + 0.045 * flat + 0.07 * absf(to.y)
	z.go = Vector3.ZERO
	z.miss = 0.0
	_turn_to(z, LEAP)
	_act.rpc(z.id, LEAP, 0)
	return true


## How many others are with them already, or on their way?
func _at_them(z: Beast, feet: Vector3) -> int:
	var n := 0
	for q: Beast in beasts.values():
		var comes := q.state == LEAP or q.state == DIG
		if q != z and (q.way if comes else q.at).distance_to(feet) < 1.7 and (comes or absf(q.at.y - feet.y) < 1.0):
			n += 1
	return n


## No way there and no room to jump: it digs itself in where its way ends, and climbs out beside them. (Nobody is safe anywhere.)
func _dig(z: Beast, p: Node, space: PhysicsDirectSpaceState3D) -> bool:
	if HordePlan.windowed(fight.game.map_id): # (1.33.0) never out of the floor on the new maps
		return false
	if z.perch > 0.0 or (not z.path.is_empty() and Vector2(z.path[-1].x - z.at.x, z.path[-1].z - z.at.z).length() > 1.0):
		return false
	var feet: Vector3 = p.global_position
	if _at_them(z, feet) >= 3:
		return false
	var at := HordePlan.beside(space, feet, (p.head as Node3D).global_rotation.y)
	if at == Vector3.INF:
		z.miss = LEAP_WAIT
		return false
	_go_down(z, at)
	return true


func _go_down(z: Beast, to: Vector3) -> void:
	z.way = to
	z.go = Vector3.ZERO
	z.miss = 0.0
	_turn_to(z, DIG)
	_act.rpc(z.id, DIG, 0)


## Out of the floor again, as a new one (the screens keep the old one until it is gone).
func _come_up(z: Beast) -> void:
	beasts.erase(z.id)
	_ids = _ids % 60000 + 1
	z.id = _ids
	z.size = ZombieBody.size_of(z.kind, z.id)
	beasts[z.id] = z
	z.at = z.way
	z.mark = z.at
	z.mark_t = 0.0
	z.stuck = 0
	z.path = PackedVector3Array()
	z.past.clear()
	var on := NavigationServer3D.map_get_closest_point(_nav(), z.at)
	z.perch = ZombieBody.RISE + 2.2 if Vector2(on.x - z.at.x, on.z - z.at.z).length() > 0.35 or absf(on.y - z.at.y) > 0.6 else 0.0
	_turn_to(z, RISE)


func _fly(z: Beast, people: Array) -> void:
	var k := clampf(z.t / z.long, 0.0, 1.0)
	_turn(z, z.way - z.off, STEP, 14.0)
	z.at = z.off.lerp(z.way, k) + Vector3.UP * 4.0 * k * (1.0 - k) * (0.45 + 0.3 * maxf(z.way.y - z.off.y, 0.0))
	if k < 1.0:
		return
	z.at = z.way
	z.mark = z.at
	z.stuck = 0
	var on := NavigationServer3D.map_get_closest_point(_nav(), z.at)
	z.perch = 2.2 if Vector2(on.x - z.at.x, on.z - z.at.z).length() > 0.35 or absf(on.y - z.at.y) > 0.6 else 0.0
	z.cool = 0.12
	z.think = 0.0
	_turn_to(z, WALK)
	if ZombieBody.is_boss(z.kind):
		_smash(z, people)
		z.cool = 1.2


## Can the big one run straight at them?
func _flat_way(z: Beast, p: Node) -> bool:
	var nav := _nav()
	for k: float in [0.25, 0.5, 0.75]:
		var at := z.at.lerp(p.global_position, k)
		var on := NavigationServer3D.map_get_closest_point(nav, at)
		if Vector2(on.x - at.x, on.z - at.z).length() > 0.3 and not shop.at_gap(at):
			return false
	return true


func _smash(z: Beast, people: Array) -> void:
	var at := z.at + Basis(Vector3.UP, z.yaw) * Vector3(0, 0, -1.3)
	_landed.rpc(at, true)
	if z.kind >= ZombieBody.FIRST_CLIP and randf() < 0.45: # (1.33.0) a map's boss smashes the machine it slams beside
		quest.slam(at)
	var reach := 2.5 if z.kind != ZombieBody.K.DIVER else 5.0 # (1.33.0) the Deep-Sea Diver's anchor sends a shockwave along the boards
	for p in people:
		var d: Vector3 = p.global_position - at
		var far := Vector2(d.x, d.z).length()
		if far < reach and d.y < 1.2 and d.y > -1.5:
			var dmg := quest.shield_takes(p, z.at, roundi(lerpf(75.0, 35.0, far / reach)))
			if dmg > 0:
				fight.hurt(p, null, _claws(dmg), {"dir": Vector3(d.x, 0, d.z).normalized(), "how": "claw", "gun": -1})
			_shoved.rpc_id(p.peer_id, (p.global_position - z.at).slide(Vector3.UP).normalized() * (10.0 if reach < 3.0 else 14.0))


## (1.33.0) Close to its prey with one of its own in the way: it steps round, to the side with more room, so they close in from all
## round as in the games this follows instead of queueing behind each other.
func _wrap(z: Beast, dir: Vector3, to: Vector3, flat: float) -> Vector3:
	var toward := Vector3(to.x, 0, to.z) / flat
	var side := toward.cross(Vector3.UP)
	var blocked := false
	var lean := 0.0
	for q: Beast in beasts.values():
		if q == z or q.state in AWAY:
			continue
		var d := Vector3(q.at.x - z.at.x, 0, q.at.z - z.at.z)
		var ahead := d.dot(toward)
		if ahead <= 0.1 or ahead > flat or absf(q.at.y - z.at.y) > 1.2:
			continue
		var across := d.dot(side)
		if absf(across) < float(WIDE[q.kind] + WIDE[z.kind]) + 0.15:
			blocked = true
		lean += signf(across) / maxf(d.length(), 0.4) # (the side the others are on)
	if not blocked:
		return dir
	var go_side := -signf(lean) if absf(lean) > 0.05 else signf(z.lane if z.lane != 0.0 else 1.0)
	return (toward * 0.35 + side * go_side).normalized()


func _nearest_folk(z: Beast) -> float:
	var near := INF
	for p in standing():
		near = minf(near, z.at.distance_to(p.global_position))
	return near


## One that gets nowhere climbs out somewhere else.
func _not_stuck(z: Beast, dt: float, p: Node, flat: float) -> void:
	z.mark_t += dt
	if z.mark_t < 2.0:
		return
	z.mark_t = 0.0
	if p != null and flat > 2.4 and z.state == WALK and (z.at.distance_to(z.mark) < 0.5 or flat > LOST_FAR and _nearest_folk(z) > LOST_FAR and not _seen_by_anybody(z)):
		z.stuck += 1
	else:
		z.stuck = 0
	z.mark = z.at
	if z.stuck < 2:
		return
	z.stuck = 0
	if HordePlan.windowed(fight.game.map_id): # (1.33.0) unseen, it goes back out and comes in by a window again
		if not _seen_by_anybody(z):
			beasts.erase(z.id)
			windows.gone(z)
			_coming.push_front(z.kind)
			if Net.args.has("horde-trace"):
				print("[PH] horde: one is stuck at %s: it comes in again by a window" % z.at.snapped(Vector3.ONE * 0.1))
		return
	var at := _hole()
	if at != Vector3.INF and at.distance_to(z.at) > 3.0:
		if Net.args.has("horde-trace"):
			print("[PH] horde: one is stuck at %s (its way ends at %s, prey %s)" % [z.at.snapped(Vector3.ONE * 0.1), z.path[-1].snapped(Vector3.ONE * 0.1) if not z.path.is_empty() else Vector3.INF, p.global_position.snapped(Vector3.ONE * 0.1)])
		_go_down(z, at)


# ------------------------------------------------------------------ server: shots at them

## (1.33.0) Can anybody see it (a clear line from their eyes to its chest)?
func _seen_by_anybody(z: Beast) -> bool:
	var space: PhysicsDirectSpaceState3D = fight.game.get_world_3d().direct_space_state
	for p in _folks():
		if not p.alive:
			continue
		var eye: Vector3 = p.global_position + Vector3.UP * 1.6
		if eye.distance_to(z.at) < 30.0 and space.intersect_ray(PhysicsRayQueryParameters3D.create(eye, z.at + Vector3.UP * 1.2, PH.LAYER_WORLD)).is_empty():
			return true
	return false


## Where they were on the screen of somebody whose news is `ms` old.
func rewind(ms: int) -> void:
	var t := Time.get_ticks_msec() - mini(ms, PH.LAG_COMP_MAX_MS) - DELAY
	_then.clear()
	for z: Beast in beasts.values():
		if z.past.is_empty():
			continue
		var a: Array = z.past[0]
		for i in range(z.past.size() - 1, -1, -1):
			if int(z.past[i][0]) <= t:
				a = z.past[i]
				if i + 1 < z.past.size():
					var b: Array = z.past[i + 1]
					var k := clampf(float(t - int(a[0])) / maxf(int(b[0]) - int(a[0]), 1), 0.0, 1.0)
					a = [t, (a[1] as Vector3).lerp(b[1], k), lerp_angle(a[2], b[2], k), lerpf(a[3], b[3], k)]
				break
		_then.append([z.id, _sunk(a[1], a[3], z.kind), a[2], z.kind, z.size, z.lost])


static func _sunk(at: Vector3, up: float, kind: int) -> Vector3:
	return at if up >= 1.0 else at - Vector3.UP * (1.0 - smoothstep(0.0, 0.86, up)) * float(ZombieBody.TALL[kind]) * 0.98


## Our own screen: where we see them (our shots show at once).
func look() -> void:
	_then.clear()
	for s: Seen in seen.values():
		_then.append([s.id, _sunk(s.at, s.up, s.kind), s.yaw, s.kind, s.size, s.body.lost if s.body != null else (ZombieBody.Lost.LEGS if s.legless else 0)])


## The first one a bullet meets before `best` metres: [distance, id, head, metres above its feet].
func ray(from: Vector3, dir: Vector3, best: float) -> Array:
	var out := []
	for t: Array in _then:
		var feet: Vector3 = t[1]
		var kind: int = t[3]
		var size: float = float(t[4]) / (float(ZombieBody.TALL[kind]) / ZombieBody.FILE_TALL) # (1 = as tall as its kind)
		var big := ZombieBody.is_boss(kind)
		var mid := feet + Vector3.UP * 0.95
		var along := (mid - from).dot(dir)
		if along < -1.5 or along > best + 1.5 or (from + dir * along).distance_to(mid) > (1.35 if not big else 1.9):
			continue
		var legless := int(t[5]) & ZombieBody.Lost.LEGS != 0
		var h: Vector2 = (HEAD[kind] if not legless else HEAD_LEGLESS) * size
		var fwd := Basis(Vector3.UP, t[2]) * Vector3.FORWARD
		var skull := feet + fwd * h.x + Vector3.UP * h.y
		var hr := (0.185 if not big else 0.24) * size
		var head := LagComp.ray_sphere(from, dir, skull, hr)
		var r := (0.25 if not big else 0.46) * size
		var neck := feet + fwd * h.x * 0.45 + Vector3.UP * (h.y - (0.30 if not big else 0.45))
		var body := _ray_bar(from, dir, feet + Vector3.UP * 0.75 * size, neck, r)
		var legs := _ray_bar(from, dir, feet + Vector3.UP * 0.1, feet + Vector3.UP * 0.8 * size, r * 0.85)
		if legless: # (on its belly, the head in front)
			body = _ray_bar(from, dir, feet + Vector3.UP * 0.2 - fwd * 0.55 * size, feet + fwd * h.x * 0.75 + Vector3.UP * 0.3 * size, r)
			legs = -1.0
		var d := INF
		for k: float in [head, body, legs]:
			if k >= 0.0:
				d = minf(d, k)
		if d < best:
			best = d
			out = [d, t[0], head >= 0.0 and head <= d + 0.14, from.y + dir.y * d - feet.y]
	return out


## Along a ray to a thick bar from `a` to `b`; -1 = past it.
static func _ray_bar(from: Vector3, dir: Vector3, a: Vector3, b: Vector3, r: float) -> float:
	var two := Geometry3D.get_closest_points_between_segments(from, from + dir * 400.0, a, b)
	var gap := two[0].distance_to(two[1])
	if gap > r:
		return -1.0
	return maxf(from.distance_to(two[0]) - sqrt(r * r - gap * gap), 0.0)


func tall(id: int) -> float:
	var z: Beast = beasts.get(id)
	return float(ZombieBody.TALL[z.kind]) if z != null else 1.78


func _pay(p: Node, n: int) -> int:
	n = roundi(n * float(fight.game.rule("pay")) / 100.0)
	if shop.twice > 0:
		n *= 2
	p.cash += n
	p.score += n
	return n


func hurt(id: int, by: Node, dmg: int, head: bool, _at: Vector3, dir: Vector3, power: float, gun: int) -> void:
	var z: Beast = beasts.get(id)
	if z == null or by == null or dmg <= 0:
		return
	var big := ZombieBody.is_boss(z.kind)
	if shop.insta > 0:
		dmg = dmg * 4 if big else z.hp
	elif big and head and z.kind >= ZombieBody.FIRST_CLIP: # (1.33.0) a map's boss: the weak spot...
		dmg = roundi(dmg * 1.5)
	elif big and z.armour > 0: # ...and its armour takes most of any other blow, until it breaks
		var soak := mini(roundi(dmg * 0.75), z.armour)
		z.armour -= soak
		dmg -= soak
		if z.armour <= 0:
			_armour_off.rpc(z.id)
	z.hp -= dmg
	if not big:
		z.slow = 0.22 if not classic() else 0.12
	if gun >= 0 and shop.twice_forged(by, gun) and randf() < 0.12: # (1.33.0) a gun forged twice: its rounds shock the ones around
		_chain(z, by)
	if z.hp > 0:
		if big:
			boss = maxi(ceili(100.0 * z.hp / z.most), 1)
		else:
			_limbs(z, dmg, head, _at, gun)
		fight._mark.rpc_id(by.peer_id, 1 if head else 0)
		fight._medal.rpc_id(by.peer_id, "", _pay(by, HIT))
		return
	kill(z, by, head, dir, power, gun)


## (1.33.0) What comes off the new maps' dead (as in the games it follows): a blast or a heavy blow low down takes the legs (it
## crawls on, slowly, and a crawler left alone keeps a wave going for whoever wants to get ready), a heavy blow higher up an arm.
func _limbs(z: Beast, dmg: int, head: bool, at: Vector3, gun: int) -> void:
	if z.kind < ZombieBody.FIRST_CLIP or ZombieBody.ROLE[z.kind] != ZombieBody.Role.PLAIN or z.state in [RISE, DIG, LEAP]:
		return
	var low := at != Vector3.ZERO and at.y - z.at.y < 0.8
	var blast := gun == Firefight.BY_GRENADE or gun == Arsenal.RAYGUN or gun == Arsenal.CANNON or gun == Arsenal.TIDE
	var was := z.lost
	if z.lost & ZombieBody.Lost.LEGS == 0 and z.hp < z.most * 0.7 and z.state == WALK:
		if (blast and randf() < 0.45) or (low and dmg >= z.most * 0.3 and randf() < 0.25):
			z.lost |= ZombieBody.Lost.LEGS
			z.pace = minf(z.pace, 0.9)
			z.go = Vector3.ZERO
	if not head and not low and dmg >= z.most * 0.28 and randf() < (0.3 if blast else 0.14):
		z.lost |= ZombieBody.Lost.ARM_L if randf() < 0.5 else ZombieBody.Lost.ARM_R
	if z.lost != was:
		_limb.rpc(z.id, z.lost, at)


## (1.33.0) What a wonder weapon does besides its hit (server). The Stormcaller Coil's bolt jumps on from where it landed to the
## nearest one, and on again (5 jumps, 9 forged); the Cryo-Blaster freezes what it hits and the ones close to it (they break
## when they die); the Tidebreaker throws everything in front of it back, the near ones dead.
func wonder(p: Node, from: Vector3, dir: Vector3, at: Vector3, gun: int, hit: Array) -> void:
	var better: bool = p.is_better(gun)
	match gun:
		Arsenal.COIL:
			var done := hit.duplicate()
			var last := at
			var path := PackedVector3Array([at])
			for i in 9 if better else 5:
				var best: Beast = null
				var near := 7.5 if better else 6.0
				for q: Beast in beasts.values():
					if q.state in AWAY or done.has(q.id):
						continue
					var d := (q.at + Vector3.UP * 1.1).distance_to(last)
					if d < near:
						near = d
						best = q
				if best == null:
					break
				done.append(best.id)
				last = best.at + Vector3.UP * 1.1
				path.append(last)
				var big := ZombieBody.is_boss(best.kind)
				hurt(best.id, p, roundi(best.most * (0.05 if big else 1.0)) + 60, false, last, (last - path[path.size() - 2]).normalized(), 0.6, gun)
				if better and beasts.has(best.id): # (the Tempest Sovereign: what lives through it stands stunned a moment)
					best.frozen = maxf(best.frozen, 1.2 if not big else 0.4)
			if path.size() > 1:
				_bolt.rpc(path, better)
				_note("coil", "the Stormcaller's arc jumps through %d" % (path.size() - 1))
		Arsenal.CRYO:
			var ids := PackedInt32Array()
			for q: Beast in beasts.values():
				if q.state in AWAY or ZombieBody.is_boss(q.kind):
					continue
				if hit.has(q.id) or (q.at + Vector3.UP).distance_to(at) < (2.4 if better else 1.6):
					q.frozen = maxf(q.frozen, 3.5 if better else 2.5)
					q.brittle = q.brittle or better
					ids.append(q.id)
			if not ids.is_empty():
				_frost.rpc(ids, 3.5 if better else 2.5)
				_note("cryo", "the Cryo-Blaster freezes %d" % ids.size())
		Arsenal.TIDE: # a ball of sea water: where it lands it turns into a whirlpool that drags them in, then bursts
			var c := at - dir * 0.35
			var pull := VORTEX_PULL * (1.75 if better else 1.0)
			_vortices.append({"at": c, "t": pull, "blasts": 2 if better else 1, "better": better, "by": p.peer_id})
			_whirl.rpc(c, pull, better)


@rpc("authority", "call_local", "unreliable")
func _bolt(path: PackedVector3Array, better: bool) -> void:
	GunFx.bolt(fight.game, path, Arsenal.ray_color(Arsenal.COIL, better), 0.2)
	Sfx.play_at(fight.game, "coil_hit", path[path.size() - 1], -2.0, 12.0)


@rpc("authority", "call_local", "reliable")
func _frost(ids: PackedInt32Array, t: float) -> void:
	for id in ids:
		var s: Seen = seen.get(id)
		if s != null and s.body != null:
			s.body.freeze(t)
			Sfx.play_at(fight.game, "frost_hit", s.at + Vector3.UP, -6.0, 8.0)


@rpc("authority", "call_local", "reliable")
func _whirl(at: Vector3, life: float, better: bool) -> void:
	GunFx.vortex(fight.game, at, life, VORTEX_REACH * (1.3 if better else 1.0), better)
	Sfx.play_at(fight.game, "tide_hit", at, -8.0, 10.0)


@rpc("authority", "call_local", "reliable")
func _burst(at: Vector3, better: bool) -> void:
	Sfx.play_at(fight.game, "tide_hit", at, 2.0, 18.0)
	if Fx.off():
		return
	var reach := VORTEX_REACH * (1.3 if better else 1.0)
	Fx.emit(fight.game, at, Fx.bit_mesh("drop"), {"amount": 70, "life": 1.0, "dir": Vector3.UP, "spread": 80.0, "vel": Vector2(4.0, 10.0),
		"grav": Vector3(0, -9.8, 0), "ramp": [Color(0.8, 0.97, 1.0), Color(0.35, 0.8, 0.85, 0.0)]})
	Fx.emit(fight.game, at + Vector3.DOWN * 0.6, Fx.quad("smoke"), {"amount": 10, "life": 0.9, "dir": Vector3.UP, "spread": 90.0, "vel": Vector2(1.5, reach * 1.2), "damp": 2.5,
		"scale": Vector2(0.7, 1.3), "grow": Vector2(1.0, 2.0), "exact": true, "ramp": [Color(0.85, 0.97, 1.0, 0.6), Color(0.6, 0.9, 0.95, 0.0)]})
	Fx.light(fight.game, at, Color(0.4, 0.95, 0.9), 4.0, reach * 2.0, 0.25)
	var me: Node = fight.game.local_player()
	if me != null and me.camera != null:
		me.add_camera_shake(2.4 * clampf(1.0 - me.camera.global_position.distance_to(at) / (reach * 3.0), 0.0, 1.0), 0.3)


func _note(key: String, what: String) -> void:
	if not _told.has(key):
		_told[key] = true
		print("[PH] horde: %s" % what)


## (1.33.0) Server: the Tidebreaker's whirlpools drag the ones near them in (along the walking floor, never through a wall), then burst.
func _pull(dt: float, nav: RID) -> void:
	for v: Dictionary in _vortices.duplicate():
		var c: Vector3 = v["at"]
		var reach := VORTEX_REACH * (1.3 if v["better"] else 1.0)
		v["t"] = float(v["t"]) - dt
		if float(v["t"]) > 0.0:
			for q: Beast in beasts.values():
				if q.state in AWAY or q.state in [OUTSIDE, TEAR, CLIMB] or q.perch > 0.0 or ZombieBody.is_boss(q.kind):
					continue
				var to := Vector3(c.x - q.at.x, 0, c.z - q.at.z)
				var d := to.length()
				if d > reach or d < 0.5 or absf(c.y - (q.at.y + 0.8)) > 2.2:
					continue
				var step := minf(VORTEX_SPEED * dt * lerpf(1.4, 0.7, d / reach), d - 0.45)
				var want := q.at + to / d * step + to.cross(Vector3.UP).normalized() * step * 0.5 # (round and in)
				var on := NavigationServer3D.map_get_closest_point(nav, want)
				if Vector2(on.x - want.x, on.z - want.z).length() < 0.3:
					q.at = Vector3(want.x, on.y, want.z)
				q.slow = maxf(q.slow, 0.4)
				q.go = Vector3.ZERO
			continue
		var by: Node = fight.game.get_player(int(v["by"]))
		var blast := reach + 0.8
		for q: Beast in beasts.values().duplicate():
			if q.state in AWAY:
				continue
			var d := (q.at + Vector3.UP).distance_to(c)
			if d > blast or not fight.game._blast_reaches(c, [q.at + Vector3.UP], null):
				continue
			var big := ZombieBody.is_boss(q.kind)
			var out := Vector3(q.at.x - c.x, 0.4, q.at.z - c.z).normalized()
			if by != null:
				hurt(q.id, by, roundi(q.most * lerpf(1.2, 0.7, d / blast) * (0.06 if big else 1.0)) + 90, false, q.at + Vector3.UP, out, 3.0, Arsenal.TIDE)
			if beasts.has(q.id) and not big:
				q.slow = 1.4
		_burst.rpc(c, v["better"])
		_note("tide", "the Tidebreaker's whirlpool bursts")
		v["blasts"] = int(v["blasts"]) - 1
		if int(v["blasts"]) > 0: # (the Maelstrom: a second pull, then a second burst)
			v["t"] = VORTEX_PULL * 0.6
		else:
			_vortices.erase(v)


## (1.33.0) A shock jumps from `z` to the ones around it (a gun forged twice).
func _chain(z: Beast, by: Node) -> void:
	var hit: Array = []
	for q: Beast in beasts.values():
		if q != z and q.state not in AWAY and q.at.distance_to(z.at) < 5.0 and hit.size() < 4:
			hit.append(q)
	var to := PackedVector3Array()
	for q: Beast in hit:
		to.append(q.at + Vector3.UP * 1.1)
		q.slow = 1.2
		var dmg := roundi(q.most * (0.6 if not ZombieBody.is_boss(q.kind) else 0.03))
		if q.hp - dmg <= 0:
			kill(q, by, false, (q.at - z.at).normalized(), 0.4, -1)
		else:
			q.hp -= dmg
	if not to.is_empty():
		_arcs.rpc(z.at + Vector3.UP * 1.1, to)


## (1.33.0) Static Soda: an empty gun reloaded shocks the ones close by (now and then).
var _zap_at := {}
func static_zap(p: Node) -> void:
	var now := Time.get_ticks_msec()
	if now < int(_zap_at.get(p.peer_id, 0)):
		return
	_zap_at[p.peer_id] = now + 5000
	var at: Vector3 = p.global_position
	var to := PackedVector3Array()
	for z: Beast in beasts.values().duplicate():
		if z.state in AWAY or z.at.distance_to(at) > STATIC_NEAR:
			continue
		to.append(z.at + Vector3.UP * 1.1)
		z.slow = 1.6
		var big := ZombieBody.is_boss(z.kind)
		hurt(z.id, p, roundi(z.most * (0.04 if big else 0.8)) + 50, false, z.at + Vector3.UP, (z.at - at).normalized(), 0.5, -1)
	_arcs.rpc(at + Vector3.UP * 1.0, to)
	_zapped.rpc(at)


@rpc("authority", "call_local", "unreliable")
func _zapped(at: Vector3) -> void:
	Sfx.play_at(fight.game, "zap_reload", at + Vector3.UP, 0.0, 10.0)
	if not Fx.off():
		Fx.ring(fight.game, at + Vector3.UP * 0.4, Color(0.6, 0.9, 1.0, 0.8), STATIC_NEAR, 0.3, 0.1)


## Blue arcs from `from` to each of `to`, there for a moment.
@rpc("authority", "call_local", "unreliable")
func _arcs(from: Vector3, to: PackedVector3Array) -> void:
	if Fx.off() or to.is_empty():
		return
	var mi := MeshInstance3D.new()
	var im := ImmediateMesh.new()
	im.surface_begin(Mesh.PRIMITIVE_LINES)
	for end in to:
		var last := from
		for s in range(1, 7):
			var nxt := from.lerp(end, s / 6.0) + Vector3(randf_range(-0.15, 0.15), randf_range(-0.15, 0.15), randf_range(-0.15, 0.15)) * (0.0 if s == 6 else 1.0)
			im.surface_add_vertex(last)
			im.surface_add_vertex(nxt)
			last = nxt
	im.surface_end()
	mi.mesh = im
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.albedo_color = Color(0.6, 0.9, 1.0)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fight.game.add_child(mi)
	Sfx.play_at(fight.game, "forged_zap", from, -6.0, 8.0)
	get_tree().create_timer(0.14).timeout.connect(mi.queue_free)


func kill(z: Beast, by: Node, head: bool, dir: Vector3, power: float, gun: int) -> void:
	beasts.erase(z.id)
	windows.gone(z)
	left = maxi(left - 1, 0)
	var big := ZombieBody.is_boss(z.kind)
	if by != null:
		by.finds += 1
		if head:
			fight._heads[by.display_name] = int(fight._heads.get(by.display_name, 0)) + 1
		var n := KILL_BASH if gun == Firefight.BY_BASH else (KILL_HEAD if head else KILL)
		fight._mark.rpc_id(by.peer_id, 3 if head else 2)
		fight._medal.rpc_id(by.peer_id, "You put the big one down" if big else "", _pay(by, n if not big else 500))
	if big:
		boss = 0
		fight._call.rpc("vo_zz_boss_dead", "") # (1.33.1) its own line when it falls
		for q: Beast in beasts.values():
			if ZombieBody.is_boss(q.kind):
				boss = maxi(ceili(100.0 * q.hp / q.most), 1)
		for p in standing():
			if p != by:
				fight._medal.rpc_id(p.peer_id, "The big one is down", _pay(p, 300))
	_fell.rpc(z.id, z.at, dir, power, head and not big and gun != Firefight.BY_BASH, gun == Firefight.BY_GRENADE or gun == Arsenal.RAYGUN)
	if z.brittle and z.frozen > 0.0: # (1.33.0) Absolute Zero: the break runs on through the frozen ones beside it
		for q: Beast in beasts.values().duplicate():
			if beasts.has(q.id) and q.frozen > 0.0 and q.at.distance_to(z.at) < SHATTER_NEAR and not ZombieBody.is_boss(q.kind):
				q.brittle = true
				_note("shatter", "Absolute Zero: the break runs on")
				kill(q, by, false, (q.at - z.at).normalized(), 0.8, Arsenal.CRYO)
	var floor_at := z.at
	if z.state == LEAP: # (a present must not hang in the air or lie on a rack)
		floor_at = z.way if z.way.y < z.off.y else z.off
	elif z.perch > 0.0:
		floor_at = z.off
	quest.killed(floor_at)
	var last_of_frenzy := frenzy and left == 0 and _coming.is_empty() and hold == 0
	shop.maybe_drop(floor_at, big or last_of_frenzy, HordeShop.Gift.AMMO if last_of_frenzy else -1)


# ------------------------------------------------------------------ server: the way out (1.32.0)

func pickup() -> Vector3:
	return HordePlan.kit(fight.game.map_id).get("exfil", HordePlan.start(fight.game.map_id))


func _all_at_pickup() -> bool:
	var up := standing()
	return not up.is_empty() and up.all(func(p: Node) -> bool: return (p.global_position as Vector3).distance_to(pickup()) < EXFIL_NEAR)


## Everybody came to the pickup: one last swarm, then they are out.
func _begin_hold() -> void:
	way_out = 0
	_hold_t = EXFIL_HOLD
	hold = ceili(_hold_t)
	_coming.clear()
	left = 0
	_next = 1.0
	_hold_on.rpc()
	print("[PH] horde: everybody is at the pickup after wave %d: hold out for %d s" % [wave, roundi(EXFIL_HOLD)])


func _holding(delta: float) -> void:
	_hold_t -= delta
	hold = maxi(ceili(_hold_t), 0)
	while _coming.size() < 6: # (they keep coming, faster and faster)
		var r := randf()
		_coming.append(ZombieBody.K.RUNNER if r < 0.45 else ZombieBody.K.NURSE if r < 0.55 else randi() % 3)
		left += 1
	_spawn(delta)
	if hold > 0:
		return
	_escaped = true
	_made_it = true
	for p in standing():
		fight.work[p.peer_id] = int(fight.work.get(p.peer_id, 0)) + 150 # (XP for getting out)
	print("[PH] horde: they got out after wave %d" % wave)
	_out.rpc()
	fight.finish(PH.RED, 0)


func bashed(p: Node, eye: Vector3, way: Vector3) -> void:
	var best: Beast = null
	var near := PH.BASH_RANGE + 0.35
	var lunge := PH.BASH_RANGE + 2.4 # (1.33.0) the knife lunges: further, straight ahead
	for t: Array in _then:
		var z: Beast = beasts.get(t[0])
		if z == null:
			continue
		var to: Vector3 = (t[1] as Vector3) + Vector3.UP * 1.2 - eye
		var d := Vector2(to.x, to.z).length() - (0.35 if ZombieBody.is_boss(z.kind) else 0.0)
		if d < near and absf(to.y) < 1.6 and (d < 0.6 or Vector2(to.x, to.z).normalized().dot(Vector2(way.x, way.z).normalized()) > 0.55):
			near = d
			best = z
		elif best == null and d < lunge and absf(to.y) < 1.4 and Vector2(to.x, to.z).normalized().dot(Vector2(way.x, way.z).normalized()) > 0.8:
			lunge = d
			best = z
	if best == null:
		return
	if not ZombieBody.is_boss(best.kind):
		best.go = Vector3(way.x, 0, way.z).normalized() * 7.0 # (it staggers back)
		best.perch = minf(best.perch, 0.25) # (off the rack with it)
		best.cool = 0.6
		if best.state == CLAW:
			_turn_to(best, WALK)
	_thud.rpc(best.id, way)
	hurt(best.id, p, 150, false, best.at + Vector3.UP * 1.2, way, 0.45, Firefight.BY_BASH) # (1.33.1: 150, one cut kills through wave 2 as the knife did)


func blast(pos: Vector3, by: Node) -> void:
	if by == null:
		return
	for z: Beast in beasts.values():
		var mid := z.at + Vector3.UP * 0.9
		var d := maxf(mid.distance_to(pos) - 0.4, 0.0)
		if d > 6.5 or not fight.game._blast_reaches(pos, [mid, mid + Vector3.UP * 0.5, mid - Vector3.UP * 0.5], null):
			continue
		var full := maxf(320.0, z.most * 0.85) if not ZombieBody.is_boss(z.kind) else maxf(320.0, z.most * 0.10)
		hurt(z.id, by, roundi(lerpf(full, full * 0.25, smoothstep(1.8, 6.5, d))), false, mid, (mid - pos).normalized(), 1.0, Firefight.BY_GRENADE)


## Something small goes off (the ray gun): `most` in the middle, a quarter of it at the edge, not for those in `but`.
func burst(pos: Vector3, by: Node, far: float, most: float, gun: int, but: Array) -> void:
	for z: Beast in beasts.values():
		if but.has(z.id):
			continue
		var mid := z.at + Vector3.UP * 0.9
		var d := maxf(mid.distance_to(pos) - 0.45, 0.0)
		if d < far and fight.game._blast_reaches(pos, [mid, mid + Vector3.UP * 0.5, mid - Vector3.UP * 0.5], null):
			hurt(z.id, by, roundi(lerpf(most, most * 0.25, d / far)), false, mid, (mid - pos).normalized(), 1.0, gun)


var _rush := {} # peer -> [where they were, how fast they go, s until the next blast]


## Ginger Boom: who slides into the dead goes off, and nothing happens to them.
func _slides(delta: float) -> void:
	for p in standing():
		if not Perks.has(p.perks, Perks.BOOM):
			_rush.erase(p.peer_id)
			continue
		var at: Vector3 = p.global_position
		var r: Array = _rush.get_or_add(p.peer_id, [at, 0.0, 0.0, 0.0])
		var went := Vector2(at.x - (r[0] as Vector3).x, at.z - (r[0] as Vector3).z).length() / maxf(delta, 0.001)
		r[0] = at
		r[1] = lerpf(float(r[1]), minf(went, 20.0), 1.0 - exp(-delta * 20.0)) # (over the net they come in steps)
		r[2] = maxf(float(r[2]) - delta, 0.0)
		# (1.32.0) the fastest of the last moment: a slide that hits one at once has stopped before the steps add up to its speed
		r[3] = maxf(float(r[1]), float(r[3]) - delta * PH.PERK_BOOM_FADE)
		if not p.crouching or float(r[2]) > 0.0 or float(r[3]) < PH.PERK_BOOM_SPEED * float(fight.game.rule("speed")) / 100.0:
			continue
		for z: Beast in beasts.values():
			var off: Vector3 = z.at - at
			if absf(off.y) < 1.5 and Vector2(off.x, off.z).length() < PH.PERK_BOOM_NEAR + (0.4 if ZombieBody.is_boss(z.kind) else 0.0):
				r[2] = PH.PERK_BOOM_WAIT
				_boom(p)
				break


func _boom(p: Node) -> void:
	var pos: Vector3 = p.global_position + Vector3.UP * 0.4
	var n := beasts.size()
	for z: Beast in beasts.values():
		var mid := z.at + Vector3.UP * 0.9
		var d := maxf(mid.distance_to(pos) - 0.4, 0.0)
		if d > PH.PERK_BOOM_RADIUS or not fight.game._blast_reaches(pos, [mid, mid + Vector3.UP * 0.5, mid - Vector3.UP * 0.5], null):
			continue
		var full := maxf(900.0, z.most * 0.6) if not ZombieBody.is_boss(z.kind) else maxf(400.0, z.most * 0.10) # (1.32.0: was all of it at every wave)
		hurt(z.id, p, roundi(lerpf(full, full * 0.35, smoothstep(2.0, PH.PERK_BOOM_RADIUS, d))), false, mid, (mid - pos).normalized(), 1.0, Firefight.BY_GRENADE)
	fight.game.tumble.blast(pos)
	_boomed.rpc(p.global_position)
	print("[PH] horde: %s slides into them and goes off (%d of them fall)" % [p.display_name, n - beasts.size()])


@rpc("authority", "call_local", "reliable")
func _boomed(at: Vector3) -> void:
	var game: Node = fight.game
	var pos := at + Vector3.UP * 0.35
	Sfx.play_at(game, "slide_boom", pos, 2.0, 30.0)
	if Fx.off():
		return
	Fx.explosion(game, pos)
	Fx.ring(game, at + Vector3.UP * 0.1, Color(0.78, 0.42, 1.0, 0.9), PH.PERK_BOOM_RADIUS, 0.5, 0.18)
	Fx.light(game, pos + Vector3.UP * 0.6, Color(0.75, 0.4, 1.0), 8.0, 11.0, 0.45)
	var me: Node = game.local_player()
	if me != null and me.camera != null:
		me.add_camera_shake(3.0 * clampf(1.0 - me.camera.global_position.distance_to(pos) / 16.0, 0.0, 1.0), 0.4)


# ------------------------------------------------------------------ server: down, and up again

func knocked(p: Node) -> void:
	p.health = 1
	if p.down:
		return
	fight.cancel_reload(p)
	var alone := _folks().size() == 1
	var own := alone and (Perks.has(p.perks, Perks.FRIEND) or not _second.has(p.peer_id))
	if own and Perks.has(p.perks, Perks.FRIEND):
		shop.juice += 1
	elif own:
		_second[p.peer_id] = true
	_down[p.peer_id] = {"left": float(fight.game.rule("bleed")), "share": 0.0, "by": 0, "own": own, "guns": [p.gun_a, p.gun_b, p.mag_a, p.spare_a, p.mag_b, p.spare_b, p.weapon]}
	p.deaths += 1
	if classic(): # (1.35.1) a little of your points goes with you
		p.cash = roundi(p.cash * 0.95)
	p.perks = 0
	shop.drop_third(p) # (1.33.0) Third Hand Tonic's gun goes with the drink
	p.max_health = int(fight.game.rule("health"))
	p.down = true
	var side: int = p.gun_b if Arsenal.sidearm(p.gun_b) else p.gun_a if Arsenal.sidearm(p.gun_a) else Arsenal.PISTOL # (1.32.0) their own sidearm
	fight.give(p, -1, side)
	_write_laid()
	_went_down.rpc(p.peer_id)
	print("[PH] horde: %s goes down in wave %d" % [p.display_name, wave])


func _write_laid() -> void:
	var out := PackedInt32Array()
	for id: int in _down:
		var d: Dictionary = _down[id]
		out.append_array([id, ceili(d["left"]), roundi(float(d["share"]) * 100.0), id if d["own"] and int(d["by"]) == 0 else int(d["by"])])
	if out != laid:
		laid = out


func _lying(delta: float) -> void:
	if _down.is_empty():
		if not laid.is_empty():
			_write_laid()
		return
	var game: Node = fight.game
	for id: int in _down.keys():
		var p: Node = game.get_player(id)
		var d: Dictionary = _down[id]
		if p == null or not p.alive:
			_down.erase(id)
			continue
		var by: Node = game.get_player(int(d["by"]))
		if by == null or not _helps(by, p):
			by = null
			for q in standing():
				if _helps(q, p):
					by = q
					break
			if by != null:
				fight.cancel_reload(by)
			d["by"] = by.peer_id if by != null else 0
		if by != null:
			d["share"] = float(d["share"]) + delta / (HELP if not Perks.has(by.perks, Perks.FRIEND) else HELP_FAST)
		elif d["own"]:
			d["share"] = float(d["share"]) + delta / SELF
		else:
			d["left"] = float(d["left"]) - delta
			d["share"] = maxf(float(d["share"]) - delta * HELP_FADES, 0.0)
		if float(d["share"]) >= 1.0:
			_up(p, by)
		elif float(d["left"]) <= 0.0:
			_bleed_out(p)
	_write_laid()


func _helps(q: Node, p: Node) -> bool:
	return q != p and q.alive and not q.down and fight.holds(q) and q.global_position.distance_to(p.global_position) < HELP_REACH


func _up(p: Node, by: Node) -> void:
	var g: Array = _down[p.peer_id]["guns"]
	_down.erase(p.peer_id)
	p.down = false
	p.health = p.max_health
	p.gun_a = g[0]
	p.gun_b = g[1]
	p.mag_a = g[2]
	p.spare_a = g[3]
	p.mag_b = g[4]
	p.spare_b = g[5]
	p.weapon = g[6]
	p.reloading = false
	_pistol_rounds(p)
	fight._load[p.peer_id] = int(fight._load.get(p.peer_id, 0)) + 1
	p.take_guns.rpc_id(p.peer_id, p.gun_a, p.gun_b, g[6])
	p.shielded = true
	fight._shield[p.peer_id] = Time.get_ticks_msec() + 2200
	if by != null:
		by.taunts += 1
		fight.work[by.peer_id] = int(fight.work.get(by.peer_id, 0)) + 10 # (1.32.0) XP for getting a friend up
		fight._medal.rpc_id(by.peer_id, "You got %s up" % p.display_name, _pay(by, HELPED))
	for z: Beast in beasts.values(): # (a little room)
		if z.at.distance_to(p.global_position) < 2.6 and not ZombieBody.is_boss(z.kind):
			z.go = (z.at - p.global_position).slide(Vector3.UP).normalized() * 6.0
			z.cool = 1.0
	_write_laid()
	_got_up.rpc(p.peer_id)
	print("[PH] horde: %s is up again (%s)" % [p.display_name, by.display_name if by != null else "alone"])


## Everybody who is down gets up (a present).
func all_up() -> void:
	for id: int in _down.keys():
		var p: Node = fight.game.get_player(id)
		if p != null:
			_up(p, null)


func _bleed_out(p: Node) -> void:
	_down.erase(p.peer_id)
	p.down = false
	p.health = 0
	p.alive = false
	p.cash = roundi(p.cash * (0.9 if classic() else 0.5 if wave < 10 else 0.7)) # (1.32.0: late in the game one bad wave costs less; 1.35.1: Classic, a tenth)
	_gone.rpc(p.peer_id, p.global_position)
	print("[PH] horde: %s has bled out" % p.display_name)


## Every screen: is that further than we ever got? (Kept in the settings.)
func record() -> String:
	if not fight.game.now_rules.is_empty(): # (only a game by the standard rules counts)
		return ""
	var id: int = fight.game.map_id
	if not HordePlan.kit(id).is_empty(): # (1.33.0) the maps made for it keep their own best round
		var was := int(Settings.best_waves.get(id, 0))
		Settings.best_wave = maxi(Settings.best_wave, wave)
		if wave <= was:
			if not Net.args.has("name"):
				Settings.save()
			return ". Your best on %s is round %d" % [MapBuilder.map_name(id), was]
		Settings.best_waves[id] = wave
		if not Net.args.has("name"):
			Settings.save()
		return "" if was == 0 else ", your best on %s yet" % MapBuilder.map_name(id)
	if wave <= Settings.best_wave:
		return ". Your best is round %d" % Settings.best_wave
	var first := Settings.best_wave == 0
	Settings.best_wave = wave
	if not Net.args.has("name"):
		Settings.save()
	return "" if first else ", further than ever"


func result() -> String:
	if _escaped:
		return "You got out after round %d!" % wave
	return "You survived %s" % ("all %d rounds" % lasted() if lasted() > 1 else "the round") if _made_it else "You made it to round %d" % maxi(wave, 1)


func stats(s: Array) -> Array:
	var out := s.filter(func(r: Array) -> bool: return str(r[0]) in ["Most kills", "Best eye"])
	var helps := {}
	var points := {}
	for p in _folks():
		helps[p.display_name] = p.taunts
		points[p.display_name] = p.score
	var h: Array = fight.game._top_pair(helps)
	var q: Array = fight.game._top_pair(points)
	out.append(["Best friend", h[0], "got %s up" % PH.plural(int(h[1]), "friend") if int(h[1]) > 0 else "-"])
	out.append(["Most points", q[0], str(int(q[1]))])
	return out


# ------------------------------------------------------------------ over the net

func _send() -> void:
	var b := PackedByteArray()
	b.resize(5 + beasts.size() * 11)
	b.encode_u32(0, Time.get_ticks_msec())
	b.encode_u8(4, beasts.size())
	var i := 5
	for z: Beast in beasts.values():
		b.encode_u16(i, z.id)
		b.encode_s16(i + 2, clampi(roundi(z.at.x * 100.0), -32000, 32000))
		b.encode_s16(i + 4, clampi(roundi(z.at.y * 100.0), -32000, 32000))
		b.encode_s16(i + 6, clampi(roundi(z.at.z * 100.0), -32000, 32000))
		b.encode_u8(i + 8, int(wrapf(z.yaw, 0.0, TAU) / TAU * 256.0) & 255)
		b.encode_u8(i + 9, z.kind | (32 if z.wild > 0.0 else 0) | (64 if z.state == RISE else 0) | (128 if z.lost & ZombieBody.Lost.LEGS != 0 else 0)) # (1.33.0: 21 kinds, five bits)
		b.encode_u8(i + 10, roundi(_out_by(z) * 255.0))
		i += 11
	_snap.rpc(b)


@rpc("authority", "call_local", "unreliable_ordered")
func _snap(b: PackedByteArray) -> void:
	if b.size() < 5 or not _on():
		return
	var ms := b.decode_u32(0)
	var ahead := float(ms) - float(Time.get_ticks_msec())
	_ahead = ahead if _snaps.is_empty() or absf(ahead - _ahead) > 600.0 else maxf(ahead, _ahead - 2.0)
	var list := {}
	var n := b.decode_u8(4)
	for k in n:
		var i := 5 + k * 11
		if i + 11 > b.size():
			break
		list[b.decode_u16(i)] = [Vector3(b.decode_s16(i + 2), b.decode_s16(i + 4), b.decode_s16(i + 6)) * 0.01,
			b.decode_u8(i + 8) / 256.0 * TAU, b.decode_u8(i + 9), b.decode_u8(i + 10) / 255.0]
	_snaps.append([ms, list])
	while _snaps.size() > 12:
		_snaps.pop_front()


## `what` it does now (a state); `arm` for the claws.
@rpc("authority", "call_local", "reliable")
func _act(id: int, what: int, arm: int) -> void:
	var s: Seen = seen.get(id)
	if s == null:
		return
	var at := s.at + Vector3.UP * 1.4
	match what:
		CLAW:
			Sfx.play_at(fight.game, "z_claw", at, -5.0, 5.0)
			if randf() < 0.5:
				Sfx.play_at(fight.game, "z_snarl", at, -4.0, 5.0)
		SMASH:
			Sfx.play_at(fight.game, "z_snarl", at, 0.0, 9.0)
		SCREAM:
			Sfx.play_at(fight.game, "z_scream", at, 2.0, 14.0)
			MapRooms.haunt(at, 2.2)
			if not Fx.off():
				get_tree().create_timer(0.4).timeout.connect(func() -> void:
					if _on():
						Fx.ring(fight.game, s.at + Vector3.UP * 0.25, Color(0.45, 1.0, 0.35, 0.8), 13.0, 0.8, 0.06))
		LEAP:
			Sfx.play_at(fight.game, "z_snarl", at, -1.0, 8.0)
		DIG:
			Sfx.play_at(fight.game, "z_groan", at, -2.0, 8.0)
			_dirt(s.at)
		ROAR:
			Sfx.play_at(fight.game, "z_roar", at, 4.0, 18.0, false)
			MapRooms.haunt(at, 1.6)
	if s.body == null:
		return
	match what:
		CLAW:
			s.body.claw(arm)
		SMASH, LEAP:
			s.body.claw(1, true)
		SCREAM, ROAR:
			s.body.howl()
		DIG:
			s.body.sink()


## (1.33.0) Something came off one of them.
@rpc("authority", "call_local", "reliable")
func _limb(id: int, lost: int, at: Vector3) -> void:
	var s: Seen = seen.get(id)
	if s == null:
		return
	s.legless = lost & ZombieBody.Lost.LEGS != 0
	var game: Node = fight.game
	var where := at if at != Vector3.ZERO else s.at + Vector3.UP * 1.0
	Sfx.play_at(game, "z_limb", where, -2.0, 7.0)
	if s.body != null:
		s.body.lost = lost
	if Fx.off():
		return
	var green := Color(0.30, 0.42, 0.10)
	Fx.emit(game, where, Fx.bit_mesh("chip"), {"amount": 14, "exact": true, "life": 0.6, "dir": Vector3.UP, "spread": 75.0,
		"vel": Vector2(1.5, 4.5), "ramp": [green, Color(green, 0.0)]})


## (1.33.0) A boss's armour broke: from now on every blow goes into it.
@rpc("authority", "call_local", "reliable")
func _armour_off(id: int) -> void:
	var s: Seen = seen.get(id)
	if s == null:
		return
	var at := s.at + Vector3.UP * 1.6
	Sfx.play_at(fight.game, "z_armour", at, 4.0, 14.0, false)
	if not Fx.off():
		Fx.emit(fight.game, at, Fx.bit_mesh("chip"), {"amount": 24, "exact": true, "life": 0.9, "dir": Vector3.UP, "spread": 80.0,
			"vel": Vector2(2.0, 6.0), "ramp": [Color(0.55, 0.52, 0.48), Color(0.55, 0.52, 0.48, 0.0)]})
	if fight.game.hud != null:
		fight.game.hud.fight.banner("Its armour is off", UiTheme.RED)


## The big one hit the floor (or ran into a wall).
@rpc("authority", "call_local", "reliable")
func _landed(at: Vector3, ground: bool) -> void:
	var game: Node = fight.game
	Sfx.play_at(game, "z_stomp", at + Vector3.UP * 0.5, 6.0, 16.0)
	if Fx.off():
		return
	if ground:
		Fx.ring(game, at + Vector3.UP * 0.12, Color(0.85, 0.78, 0.65, 0.5), 2.7, 0.35, 0.16)
	Fx.floor_dust(game, at, 1.3, 1.6)
	Fx.emit(game, at + Vector3.UP * 0.1, Fx.bit_mesh("chip"), {"amount": 16, "life": 0.7, "dir": Vector3.UP, "spread": 60.0, "vel": Vector2(2.0, 5.5), "ramp": [Color(0.45, 0.4, 0.34), Color(0.45, 0.4, 0.34, 0.0)]})
	var me: Node = game.local_player()
	if me != null and me.camera != null:
		me.add_camera_shake(3.2 * clampf(1.0 - me.camera.global_position.distance_to(at) / 14.0, 0.0, 1.0), 0.45)


## To whoever is thrown aside.
@rpc("authority", "call_local", "reliable")
func _shoved(v: Vector3) -> void:
	var me: Node = fight.game.local_player()
	if me != null and me.alive:
		me._knockback = v
		me.add_camera_shake(4.0, 0.35)


@rpc("authority", "call_local", "unreliable")
func _thud(id: int, way: Vector3) -> void:
	var s: Seen = seen.get(id)
	if s == null:
		return
	Sfx.play_at(fight.game, "flesh", s.at + Vector3.UP * 1.3, 2.0)
	if s.body != null:
		s.body.flinch(way)


@rpc("authority", "call_local", "reliable")
func _fell(id: int, at: Vector3, dir: Vector3, power: float, popped: bool, blown: bool) -> void:
	var s: Seen = seen.get(id)
	for q: Array in _snaps:
		(q[1] as Dictionary).erase(id)
	seen.erase(id)
	var game: Node = fight.game
	if s != null:
		at = s.at
	Sfx.play_at(game, "z_die" if not popped else "headshot_kill", at + Vector3.UP * 1.3, -2.0 if not popped else -6.0, 6.0)
	if s == null:
		return
	if s.body != null and s.body.frost > 0.0 and not ZombieBody.is_boss(s.kind): # (1.33.0) frozen: it breaks like glass
		Sfx.play_at(game, "frost_shatter", at + Vector3.UP, 0.0, 10.0)
		if not Fx.off():
			for h: float in [0.4, 1.0, 1.5]:
				Fx.emit(game, at + Vector3.UP * h, Fx.bit_mesh("shard"), {"amount": 22, "life": 1.1, "dir": Vector3.UP, "spread": 90.0, "vel": Vector2(1.5, 5.5),
					"grav": Vector3(0, -9.8, 0), "ramp": [Color(0.85, 0.95, 1.0), Color(0.55, 0.8, 0.95, 0.0)]})
			Fx.emit(game, at + Vector3.UP, Fx.quad("smoke"), {"amount": 8, "life": 1.0, "spread": 90.0, "vel": Vector2(0.4, 1.6), "damp": 2.0, "scale": Vector2(0.4, 0.8),
				"grow": Vector2(0.6, 1.8), "exact": true, "ramp": [Color(0.9, 0.97, 1.0, 0.5), Color(0.8, 0.92, 1.0, 0.0)]})
		if s.root != null:
			s.root.queue_free()
		return
	if s.body != null:
		var big := ZombieBody.is_boss(s.kind)
		var green := Color(0.30, 0.42, 0.10)
		var up := Vector3.UP * (float((HEAD[s.kind] as Vector2).y) if popped else 1.1)
		Fx.emit(game, at + up, Fx.bit_mesh("chip"), {"amount": 26 if popped or blown or big else 12, "exact": true, "life": 0.7, "dir": (dir + Vector3.UP * 0.7).normalized(), "spread": 65.0,
			"vel": Vector2(1.5, 6.0 if popped or blown else 4.0), "ramp": [green, Color(green, 0.0)]})
		Fx.smoke(game, at + up, 3 if popped else 2, 0.22, Color(green.lightened(0.12), 0.4), 0.5, 0.1, 1.2)
		s.body.fall(game, dir, power if not blown else 1.0, popped)
		if big:
			Sfx.play_at(game, "z_roar", at + Vector3.UP * 2.0, 0.0, 16.0, false)
	if s.root != null:
		s.root.queue_free()


@rpc("authority", "call_local", "reliable")
func _wave_on(n: int, big: bool) -> void:
	Sfx.play_ui(fight.game, "wave_start", -5.0)
	var k := HordePlan.kit(fight.game.map_id)
	if n == 1 and k.has("intro"): # (1.33.0) the map's name, place and date typed in the corner
		HordeHud.intro_at = Time.get_ticks_msec() + 700
		get_tree().create_timer(0.7).timeout.connect(func() -> void: Sfx.play_ui(fight.game, "intro_type", -4.0))
	if big and not k.is_empty(): # (1.33.0) a map's boss: a warning first, its own line
		Sfx.play_ui(fight.game, "boss_warn", -2.0)
		var line := "vo_zz_boss_%s" % k.get("key", "")
		Sfx.play_voice(fight.game, line, 1.6)
		var cam0 := get_viewport().get_camera_3d()
		if cam0 != null:
			MapRooms.haunt(cam0.global_position, 3.0)
		if fight.game.hud:
			fight.game.hud.fight.banner("Round %d: %s is coming" % [n, str(k.get("boss_name", "something big"))], UiTheme.RED)
		return
	if big: # (1.33.0: the Zombies announcer keeps quiet at a new wave; the round sting says it)
		Sfx.play_voice(fight.game, "vo_zz_boss", 1.3)
	var cam := get_viewport().get_camera_3d()
	if cam != null:
		MapRooms.haunt(cam.global_position, 2.6 if big else 1.4)
	if fight.game.hud and not classic(): # (1.35.1: Classic, the chalk and the sting say it)
		fight.game.hud.fight.banner("Round %d" % n if not big else "Round %d: something big is coming" % n, UiTheme.RED)


@rpc("authority", "call_local", "reliable")
func _wave_off() -> void:
	Sfx.play_ui(fight.game, "wave_end", -5.0) # (1.33.0: no announcer line here any more, as in the games it follows)


@rpc("authority", "call_local", "reliable")
func _went_down(id: int) -> void:
	var game: Node = fight.game
	var p: Node = game.get_player(id)
	var me: Node = game.local_player()
	if p == null or me == null:
		return
	Sfx.play_at(game, "die", p.global_position + Vector3.UP)
	if p == me:
		Sfx.play_ui(game, "lose", -9.0)
	else:
		Sfx.play_voice(game, "vo_zz_down", 0.3)
		if game.hud:
			game.hud.fight.banner("%s is down!" % p.display_name, UiTheme.RED)


@rpc("authority", "call_local", "reliable")
func _got_up(id: int) -> void:
	var p: Node = fight.game.get_player(id)
	if p != null:
		Sfx.play_at(fight.game, "powerup", p.global_position + Vector3.UP, -4.0)


@rpc("authority", "call_local", "reliable")
func _gone(id: int, at: Vector3) -> void:
	var p: Node = fight.game.get_player(id)
	if p == null:
		return
	Sfx.play_at(fight.game, "die", at + Vector3.UP * 0.5)
	p.death_show(at, Vector3.ZERO, 0.2, at + Vector3.UP, "bullet")


# ------------------------------------------------------------------ every screen: drawing them

func _drop_screen() -> void:
	for s: Seen in seen.values():
		if s.root != null:
			s.root.queue_free()
	seen.clear()
	_snaps.clear()
	_few_t = 0.0
	if _floor_for != null:
		_lift_floor()


func _process(delta: float) -> void:
	if Net.args.has("horde-trace") and fight != null and fight.game != null and fight.game.phase == PH.Phase.HUNTING and DisplayServer.get_name() != "headless":
		_trace(delta, _body_usec)
	if gloom != null and fight != null and fight.game != null:
		gloom.step(delta, fight.game, _on() and fight.game._map != null)
	if not _on():
		if not seen.is_empty() or _floor_for != null:
			_drop_screen()
		return
	var game: Node = fight.game
	if game._map == null:
		return
	_lay_floor()
	if game.phase != PH.Phase.HUNTING:
		return
	_flare_look(delta)
	_place(delta)
	_few_t = _few_t + delta if rest == 0 and left > 0 and left <= 2 and seen.size() == left else 0.0
	if DisplayServer.get_name() == "headless":
		return
	var t0 := Time.get_ticks_usec()
	_draw_them(delta)
	_sounds(delta)
	_body_usec = Time.get_ticks_usec() - t0


var _tr: Array = [0.0, 0, 0.0, 0.0, 0.0]
var _body_usec := 0

## --horde-trace on a player's PC: how long the frames are with so many zombies on the screen.
func _trace(delta: float, usec: int) -> void:
	_tr[0] += delta
	_tr[1] += 1
	_tr[2] = maxf(_tr[2], delta)
	_tr[3] += usec * 0.001
	if _tr[0] < 4.0:
		return
	var view := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(view, true)
	print("[PH] horde frames: %.1f ms each (%.0f a second), worst %.0f ms, bodies %.2f ms, %d zombies, %d draw calls, scripts %.1f ms, drawing %.1f ms, graphics card %.1f ms, physics %.1f ms with %d awake, shadows %d of the draw calls" % [
		_tr[0] * 1000.0 / _tr[1], _tr[1] / _tr[0], _tr[2] * 1000.0, _tr[3] / _tr[1], seen.size(),
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0,
		RenderingServer.viewport_get_measured_render_time_cpu(view) + RenderingServer.get_frame_setup_time_cpu(), RenderingServer.viewport_get_measured_render_time_gpu(view),
		Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0, Performance.get_monitor(Performance.PHYSICS_3D_ACTIVE_OBJECTS),
		RenderingServer.viewport_get_render_info(view, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME)])
	_tr = [0.0, 0, 0.0, 0.0, 0.0]


## Between which two snapshots are we? Everybody stands where they were then.
func _place(delta: float) -> void:
	if _snaps.is_empty():
		return
	var t := Time.get_ticks_msec() + _ahead - DELAY
	var a: Array = _snaps[0]
	var b: Array = _snaps[0]
	for i in range(_snaps.size() - 1, -1, -1):
		if float(_snaps[i][0]) <= t:
			a = _snaps[i]
			b = _snaps[mini(i + 1, _snaps.size() - 1)]
			break
	var k := clampf((t - float(a[0])) / maxf(float(b[0]) - float(a[0]), 1.0), 0.0, 1.0)
	var now := Time.get_ticks_msec()
	var from: Dictionary = a[1]
	var to: Dictionary = b[1]
	for id: int in to:
		var q: Array = to[id]
		var o: Array = from.get(id, q)
		if (o[0] as Vector3).distance_to(q[0]) > 3.0: # (it climbs out somewhere else)
			o = q
		var at := (o[0] as Vector3).lerp(q[0], k)
		var s: Seen = seen.get(id)
		if s != null and s.at.distance_to(at) > 3.0:
			if s.root != null:
				s.root.queue_free()
			s = null
		if s == null:
			s = _meet(id, int(q[2]) & 31, at)
			s.yaw = q[1]
			seen[id] = s
			if int(q[2]) & 64 != 0:
				_climbs(s)
		elif delta > 0.0:
			s.vel = s.vel.lerp((at - s.at) / delta, 1.0 - exp(-delta * 14.0))
		s.at = at
		s.yaw = lerp_angle(o[1], q[1], k)
		s.wild = int(q[2]) & 32 != 0
		if int(q[2]) & 128 != 0 and not s.legless: # (it came in after its legs came off)
			s.legless = true
			if s.body != null:
				s.body.lost |= ZombieBody.Lost.LEGS
		s.up = lerpf(o[3], q[3], k)
		s.ms = now
	for id: int in seen.keys():
		var s: Seen = seen[id]
		if now - s.ms > 700:
			if s.root != null:
				s.root.queue_free()
			seen.erase(id)


func _meet(id: int, kind: int, at: Vector3) -> Seen:
	var s := Seen.new()
	s.id = id
	s.kind = kind
	s.size = ZombieBody.size_of(kind, id)
	s.at = at
	if DisplayServer.get_name() != "headless":
		s.root = Node3D.new()
		s.root.name = "Z%d_%d" % [id, Time.get_ticks_msec()]
		add_child(s.root)
		s.body = ZombieBody.make_zombie(kind, id)
		s.root.add_child(s.body)
		s.patch = HordeGloom.patch()
		s.patch.size *= Vector3(s.size, 1.0, s.size) * (1.0 if not ZombieBody.is_boss(kind) else 1.15)
		s.root.add_child(s.patch)
		s.root.global_position = at
	return s


func _climbs(s: Seen) -> void:
	var game: Node = fight.game
	Sfx.play_at(game, "z_groan" if not ZombieBody.is_boss(s.kind) else "z_roar", s.at + Vector3.UP * 0.5, 0.0, 7.0)
	if s.body == null:
		return
	s.body.climb_out()
	_dirt(s.at)


## Earth is thrown up where one of them comes out of the floor, or goes into it.
func _dirt(at: Vector3) -> void:
	if Fx.off():
		return
	var game: Node = fight.game
	var dirt := Color(0.24, 0.19, 0.13)
	Fx.emit(game, at + Vector3.UP * 0.05, Fx.bit_mesh("chip"), {"amount": 22, "life": 0.9, "life_rand": 0.5, "explosive": 0.35, "dir": Vector3.UP, "spread": 38.0, "vel": Vector2(1.8, 4.6), "radius": 0.3,
		"scale": Vector2(0.8, 2.2), "ramp": [dirt, Color(dirt, 0.0)]})
	Fx.floor_dust(game, at, 0.6, 1.2)


func _draw_them(delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	var eye := cam.global_position if cam != null else Vector3.ZERO
	var people := standing()
	for s: Seen in seen.values():
		s.root.global_position = s.at
		s.root.rotation.y = s.yaw
		s.patch.modulate.a = 0.62 * s.up
		s.owed += delta
		var far := s.at.distance_to(eye)
		var hidden := cam != null and cam.is_position_behind(s.at + Vector3.UP) and far > 3.0
		if s.owed < (0.0 if far < 14.0 else (0.03 if far < 26.0 else 0.06)) + (0.08 if hidden else 0.0): # (far away and behind us: fewer steps, nobody sees it)
			continue
		var close := 99.0
		for p in people:
			close = minf(close, s.at.distance_to(p.global_position))
		s.body.hungry = move_toward(s.body.hungry, 1.0 if close < 4.5 else 0.0, s.owed * 3.0)
		s.body.wild = move_toward(s.body.wild, 1.0 if s.wild else 0.0, s.owed * 3.0)
		s.body.walk(s.owed, Basis(Vector3.UP, -s.yaw) * s.vel, s.yaw)
		s.owed = 0.0


var _scream_ms := 0 # (1.33.1) no sprinter screams again before this


func _sounds(delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null or seen.is_empty():
		return
	var eye := cam.global_position
	_groan_t -= delta
	if _groan_t <= 0.0:
		_groan_t = randf_range(0.5, 1.5) if seen.size() > 4 else randf_range(1.2, 2.8)
		var near := seen.values().filter(func(s: Seen) -> bool: return s.at.distance_to(eye) < 24.0 and not ZombieBody.is_boss(s.kind))
		if not near.is_empty():
			var s: Seen = near[randi() % near.size()]
			var fast := s.wild or s.kind == ZombieBody.K.RUNNER or s.vel.length() > 4.8
			var now := Time.get_ticks_msec()
			if fast and now > _scream_ms and randf() < 0.3: # (1.33.1) a sprinter's scream as it comes on, now and then (not every groan)
				_scream_ms = now + randi_range(5000, 9000)
				Sfx.play_at(fight.game, "z_scream", s.at + Vector3.UP * 1.5, randf_range(-6.0, -2.0), 6.0, true)
			else:
				Sfx.play_at(fight.game, "z_snarl" if fast else "z_groan", s.at + Vector3.UP * 1.5, randf_range(-5.0, 0.0), 5.0, true)
	var crowd := 0 # (1.35.1) their feet: the more of them near, the louder they come
	for s: Seen in seen.values():
		crowd += int(s.up >= 1.0 and s.at.distance_to(eye) < 10.0)
	var loud := -17.0 + minf(crowd, 12.0) * 0.7
	for s: Seen in seen.values():
		if s.up < 1.0:
			continue
		if not ZombieBody.is_boss(s.kind):
			var v := s.vel.length()
			if v < 0.4 or s.at.distance_to(eye) > 9.0:
				continue
			s.foot += v * delta
			if s.foot > (0.62 if v < 3.0 else 0.9):
				s.foot = 0.0
				Sfx.play_at(fight.game, "scrape" if v < 3.0 else "step", s.at, loud + randf_range(-2.0, 1.0), 4.0, true) # (the slow ones drag their feet)
			continue
		s.foot += s.vel.length() * delta
		if s.foot > 1.35:
			s.foot = 0.0
			var d := s.at.distance_to(eye)
			Sfx.play_at(fight.game, "z_stomp", s.at, -5.0, 10.0)
			var me: Node = fight.game.local_player()
			if me != null and d < 10.0:
				me.add_camera_shake(0.55 * (1.0 - d / 10.0), 0.12)


## A bullet hit flesh at `at`: whoever is there jerks.
func struck_at(at: Vector3, way: Vector3) -> void:
	var best: Seen = null
	var near := 1.3
	for s: Seen in seen.values():
		var d := Vector2(s.at.x - at.x, s.at.z - at.z).length()
		if d < near and at.y > s.at.y - 0.2 and at.y < s.at.y + 2.5:
			near = d
			best = s
	if best != null and best.body != null:
		if at.y - best.at.y > ZombieBody.TALL[best.body.kind] * best.body.size * 0.83:
			best.body.flinch_head(way) # (it snaps back)
		else:
			best.body.flinch(way)


## Owner: the speed somebody can have with the dead in the way.
func round_them(p: Node, v: Vector3) -> Vector3:
	for s: Seen in seen.values():
		if s.up < 0.8:
			continue
		var d: Vector3 = s.at - p.global_position
		if absf(d.y) > 1.6:
			continue
		d.y = 0.0
		var room: float = 0.36 + float(WIDE[s.kind])
		var far := d.length()
		if far > room or far < 0.01:
			continue
		d /= far
		v -= d * maxf(v.dot(d), 0.0)
		v -= d * (room - far) * 5.0
	return v


# ------------------------------------------------------------------ the use key

## Who is down and near enough to help? [] or [player, how far, who helps]
func _fallen_near(me: Node) -> Array:
	for i in range(0, laid.size(), 4):
		var p: Node = fight.game.get_player(laid[i])
		if p != null and p != me and p.global_position.distance_to(me.global_position) < HELP_REACH:
			return [p, laid[i + 2] / 100.0, laid[i + 3]]
	return []


## Is this player helping somebody up right now?
func helping(p: Node) -> bool:
	for i in range(0, laid.size(), 4):
		if laid[i + 3] == p.peer_id and laid[i] != p.peer_id:
			return true
	return false


func prompt(me: Node) -> Array:
	if fight.game.phase != PH.Phase.HUNTING or not me.alive or me.down:
		return []
	var f := _fallen_near(me)
	if not f.is_empty():
		var busy: bool = int(f[2]) == me.peer_id
		return [Net.key_text("use"), ("Helping %s up" if busy else "Hold to help %s up") % f[0].display_name, f[1] if busy else 0.0, true]
	var w := windows.prompt(me) if HordePlan.windowed(fight.game.map_id) else []
	if w.is_empty():
		w = quest.prompt(me)
	return w if not w.is_empty() else shop.prompt(me)


func use_pressed(p: Node) -> void:
	if p.down or not p.alive or fight.game.phase != PH.Phase.HUNTING or not _fallen_near(p).is_empty():
		return
	if HordePlan.windowed(fight.game.map_id) and not windows.prompt(p).is_empty(): # (held: the server nails the planks)
		return
	if quest.use_pressed(p):
		return
	shop.use_pressed(p)


# ------------------------------------------------------------------ HUD

func signs(_me: Node) -> Array:
	var out := []
	for i in range(0, laid.size(), 4):
		var p: Node = fight.game.get_player(laid[i])
		if p != null and p != fight.game.local_player():
			out.append({"at": p.global_position + Vector3.UP * 1.3, "text": p.display_name, "color": UiTheme.RED, "letter": "+", "busy": laid[i + 1] < 15, "share": laid[i + 2] / 100.0,
				"sub": "down, %d s" % laid[i + 1] if laid[i + 3] == 0 else "getting up"})
	if _few_t > 7.0 and (not classic() or bool(fight.game.rule("counter"))): # (1.35.1: Classic, only by the rule)
		for s: Seen in seen.values():
			if not ZombieBody.is_boss(s.kind):
				out.append({"at": s.at + Vector3.UP * 2.1, "text": "The last one" if left == 1 else "One of the last", "color": Color(0.36, 0.5, 0.16), "letter": "Z", "sub": ""})
	if way_out == 1 or hold > 0: # (1.32.0) the pickup
		out.append({"at": pickup() + Vector3.UP * 1.6, "text": "Pickup" if hold == 0 else "Hold out here", "color": Color(0.95, 0.3, 0.2), "letter": "!",
			"busy": true, "sub": "everybody here when the pause ends" if hold == 0 else "%d s" % hold})
	out.append_array(shop.signs())
	return out


## (1.33.0) What the music plays: the hidden song, a boss, a special round, a clearance sale, or the Zombies loop.
func music() -> String:
	var k := HordePlan.kit(fight.game.map_id)
	if not k.is_empty():
		if quest.get_at(HordeQuest.S_SONG_T) > 0:
			return str(k["songs"]["sound"])
		if boss > 0 and rest == 0:
			return "boss_%s_loop" % str(k.get("key", "manor"))
		if frenzy and rest == 0:
			return "special_%s_loop" % str(k.get("key", "manor"))
	if shop.sale > 0:
		return "sale_loop"
	return "zombies_loop"


func draw_top(h: FightHud, me: Node) -> void:
	HordeHud.draw(self, h, me)


# ------------------------------------------------------------------ every screen: frenzies and the way out (1.32.0)

@rpc("authority", "call_local", "reliable")
func _frenzy_on(n: int) -> void:
	var k := HordePlan.kit(fight.game.map_id)
	if not k.is_empty(): # (1.33.0) the map's own special round
		var line := "vo_zz_special_%s" % k.get("key", "")
		Sfx.play_voice(fight.game, line, 0.9)
		if fight.game.hud:
			fight.game.hud.fight.banner("Round %d: %s" % [n, str(k.get("special_name", "a special round"))], k.get("special_light", Color(1.0, 0.55, 0.15)))
		return
	Sfx.play_voice(fight.game, "vo_frenzy", 0.9)
	if fight.game.hud:
		fight.game.hud.fight.banner("Round %d: frenzy! Only the fast ones" % n, Color(1.0, 0.55, 0.15))


@rpc("authority", "call_local", "reliable")
func _exfil_open() -> void:
	Sfx.play_voice(fight.game, "vo_zz_exfil", 1.2) # (1.33.1: the Zombies announcer's own lines, not the 1.32 ones)
	if fight.game.hud:
		fight.game.hud.fight.banner("The pickup is here: all of you at it when the pause ends, and you get out", Color(0.95, 0.3, 0.2))


@rpc("authority", "call_local", "reliable")
func _hold_on() -> void:
	Sfx.play_ui(fight.game, "wave_start", -3.0)
	Sfx.play_voice(fight.game, "vo_zz_exfil_go", 0.6)
	if fight.game.hud:
		fight.game.hud.fight.banner("Hold out for %d seconds!" % roundi(EXFIL_HOLD), UiTheme.RED)


@rpc("authority", "call_local", "reliable")
func _out() -> void:
	Sfx.play_voice(fight.game, "vo_zz_escaped", 0.4)


## The pickup's flare: a red light that sputters on the floor while it waits and while they hold out there.
func _flare_look(delta: float) -> void:
	var want := (way_out == 1 or hold > 0) and DisplayServer.get_name() != "headless"
	if not want:
		if _flare != null:
			_flare.queue_free()
			_flare = null
		return
	if _flare == null:
		_flare = Node3D.new()
		_flare.name = "Flare"
		fight.game.add_child(_flare)
		_flare.global_position = pickup() + Vector3.UP * 0.08
		var stick := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.025
		cyl.bottom_radius = 0.025
		cyl.height = 0.24
		stick.mesh = cyl
		stick.rotation.z = PI * 0.5
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.85, 0.12, 0.08)
		mat.emission_enabled = true
		mat.emission = Color(1.0, 0.25, 0.12)
		mat.emission_energy_multiplier = 3.0
		stick.material_override = mat
		_flare.add_child(stick)
		var l := OmniLight3D.new()
		l.name = "Light"
		l.light_color = Color(1.0, 0.28, 0.16)
		l.omni_range = 9.0
		l.shadow_enabled = false
		l.position = Vector3(0, 0.35, 0)
		_flare.add_child(l)
		var hiss := AudioStreamPlayer3D.new()
		hiss.stream = Sfx.stream("fuse_loop")
		hiss.bus = Sfx.bus("Effects")
		hiss.volume_db = -12.0
		hiss.max_distance = 18.0
		hiss.autoplay = true
		_flare.add_child(hiss)
	var light := _flare.get_node("Light") as OmniLight3D
	light.light_energy = 2.6 + 0.9 * sin(Time.get_ticks_msec() * 0.031) * sin(Time.get_ticks_msec() * 0.017)
	if randf() < delta * 14.0:
		Fx.emit(fight.game, _flare.global_position + Vector3.UP * 0.05, Fx.bit_mesh("spark"), {"amount": 3, "life": 0.5, "dir": Vector3.UP, "spread": 35.0,
			"vel": Vector2(0.6, 1.8), "ramp": [Color(1.0, 0.55, 0.3), Color(1.0, 0.2, 0.1, 0.0)]})
