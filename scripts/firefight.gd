class_name Firefight
extends Node
## The shooter modes (1.30.0): sides, guns, damage, health that comes back, returning to the fight, points, and who wins. A child
## of the game on every peer ("Fight"); the server decides, the RPCs at the end show it. Gunner is the owner's side of it,
## FightHud what one sees, Arsenal what the guns do. Team Deathmatch and Free for All are in here; the others add their
## own rules: RoomFight, BombFight, Horde (children of this node, always there, so that what they sync has a place).

const NOBODY := 0

var game: Node
var work := {} # server (1.32.0): peer -> XP earned by the game's own work (plants, defuses, time in the room, revives)
var mode := 0: # synced: what is being played right now (PH.Mode, 0 = not a shooter mode or no round)
	set(v):
		if v == mode:
			return
		mode = v
		if game != null and game.players_root != null:
			for p in game.all_players():
				p._apply_form()
		if mode == 0:
			_tidy()
var red := 0 # synced: kills, points or rounds won
var blue := 0
var goal := 0 # synced: how many it takes

var room: RoomFight
var bomb: BombFight
var horde: Horde
var streaks: Streaks # (1.34.0) score streaks in Team Deathmatch, Free for All and Hold the Room

# --- server ---
var _shield := {} # peer -> when it ends (ms)
var _back := {} # peer -> s until they are back
var _hit_ms := {} # peer -> the last time something hurt them
var _heal := {} # peer -> health owed
var _dealt := {} # victim -> {attacker: [damage, ms]}
var _streak := {} # peer -> kills since they came back
var _best_streak := {} # name -> the longest of them
var _multi := {} # peer -> [kills in a row, ms of the last one]
var _heads := {} # name -> kills by a shot to the head
var _patched := {} # server (1.32.0): medic peer -> health given back to friends, towards the next MEDIC_CREDIT
var _far := ["", 0.0] # the longest shot that ended somebody
var _picks := {} # peer -> the main gun they want
var _roles := {} # peer -> [knack (the class whose knack it is), main gun, sidearm, name] (Loadouts; a custom class too)
var _next_ms := {} # [peer, gun] -> when the next shot is accepted
var _next_bash := {}
var _load := {} # peer -> number of the reload that runs
var _used: Array = [] # [place, ms]: where somebody came back lately
var _fell: Array = [] # [place, ms]: where somebody went down lately
var _first := false # somebody went down already
var _nearly := false
var _over := false

var _holds := {} # peer -> the use key is down

# --- here ---
var _holding := false
var _own: Array = [] # our shots the server has not reported yet (see game._own_shots)


func _init() -> void:
	room = RoomFight.new()
	room.name = "Room"
	bomb = BombFight.new()
	bomb.name = "Bomb"
	horde = Horde.new()
	horde.name = "Horde"
	streaks = Streaks.new()
	streaks.name = "Streaks"
	for r: Node in [room, bomb, horde, streaks]:
		r.set("fight", self)
		add_child(r)


func _process(_delta: float) -> void:
	if game == null or mode == 0: # (1.34.0: every shooter mode: a supply drop is opened with it too)
		return
	var me: Node = game.local_player()
	var on: bool = me != null and live() and me.alive and me._wants("use")
	if on != _holding: # (the server does the rest)
		_holding = on
		_hold.rpc_id(1, on)


@rpc("any_peer", "call_local", "reliable")
func _hold(on: bool) -> void:
	if multiplayer.is_server():
		_holds[multiplayer.get_remote_sender_id()] = on


## Server: does this player hold the use key down?
func holds(p: Node) -> bool:
	return bool(_holds.get(p.peer_id, false))


## Busy with both hands: no walking, no shooting.
func pinned(p: Node) -> bool:
	return (mode == PH.Mode.BOMB and bomb.busy == p.peer_id and bomb.busy != 0) or (mode == PH.Mode.ZOMBIES and horde.helping(p))


## What is synced, as paths from the game (FightSync, 1.32.0: PhaseSync before).
static func synced() -> Array:
	return ["Fight:mode", "Fight:red", "Fight:blue", "Fight:goal"] + RoomFight.SYNCED + BombFight.SYNCED + Horde.SYNCED


func teams() -> bool:
	return mode == PH.Mode.TDM or mode == PH.Mode.ROOM or mode == PH.Mode.BOMB


## The fight is on (not the countdown, not the results).
func live() -> bool:
	return mode != 0 and game.phase == PH.Phase.HUNTING


## Does `a` fight `b`?
func foes(a: Node, b: Node) -> bool:
	return a != b and a.team == PH.Team.HUNTER and b.team == PH.Team.HUNTER and (a.side == 0 or a.side != b.side)


## Can `a` hurt `b`? Their enemies, and their own side if that is allowed (friendly).
func hurts(a: Node, b: Node) -> bool:
	return foes(a, b) or (a != b and teams() and a.team == PH.Team.HUNTER and b.team == PH.Team.HUNTER and bool(game.rule("friendly")))


## The colour of somebody's shirt: their side's, or one of their own.
func shirt(p: Node) -> Color:
	if mode == 0:
		return Color(0, 0, 0, 0)
	if teams() and p.side > 0:
		return PH.SIDE_SHIRTS[p.side]
	return PropLibrary.SHIRTS[p._lobby_slot() % PropLibrary.SHIRTS.size()]


## May this player choose a gun right now (the number keys)?
func choosing(p: Node) -> bool:
	return mode != 0 and mode != PH.Mode.ZOMBIES and (int(game.rule("guns")) == 0 or int(game.rule("guns")) == Loadouts.RULE) and (game.phase == PH.Phase.HIDING or (game.phase == PH.Phase.HUNTING and not p.alive and comes_back()))


## How long the picture of who did it stays.
func cam_time(_p: Node) -> float:
	return float(game.rule("respawn")) if comes_back() else PH.KILL_CAM_TIME


## Does everybody come back by themselves?
func comes_back() -> bool:
	return mode == PH.Mode.TDM or mode == PH.Mode.FFA or mode == PH.Mode.ROOM


## HUD: the key to press right now, what it does, how far it is, and whether it works: [] = nothing.
func prompt(me: Node) -> Array:
	match mode:
		PH.Mode.BOMB:
			return bomb.prompt(me)
		PH.Mode.ZOMBIES:
			return horde.prompt(me)
	return streaks.prompt(me) if streaks.on() else []


## HUD: what stands where the clock is, if it is not the clock: [text, in red].
func clock(me: Node) -> Array:
	return bomb.clock(me) if mode == PH.Mode.BOMB else []


func goal_line(me: Node) -> String:
	match mode:
		PH.Mode.ROOM:
			return "first to %d" % goal
		PH.Mode.BOMB:
			return bomb.line(me)
	return "first to %d kills" % goal


## HUD, before the fight: [line, colour].
func start_line(me: Node) -> Array:
	if mode == PH.Mode.BOMB:
		return bomb.start_line(me)
	if teams() and me.side > 0:
		return ["You are %s. First to %d%s" % [PH.SIDE_NAMES[me.side], goal, " kills" if mode == PH.Mode.TDM else " points"], PH.SIDE_COLORS[me.side].lightened(0.35)]
	return [PH.MODE_LINES[mode] + (". First to %d kills" % goal if mode == PH.Mode.FFA else ""), UiTheme.PAPER]


## HUD: the places that matter (FightHud._draw_sign).
func signs(me: Node) -> Array:
	match mode:
		PH.Mode.ROOM:
			return room.signs(me)
		PH.Mode.BOMB:
			return bomb.signs(me)
		PH.Mode.ZOMBIES:
			return horde.signs(me)
	return []


# ------------------------------------------------------------------ server: a fight begins and ends

func begin(players: Array, what: int) -> void:
	red = 0
	blue = 0
	_over = false
	_first = false
	_nearly = false
	_far = ["", 0.0]
	work.clear()
	_patched.clear()
	for d: Dictionary in [_shield, _back, _hit_ms, _heal, _dealt, _streak, _best_streak, _multi, _heads, _next_ms, _next_bash]:
		d.clear()
	_used.clear()
	_fell.clear()
	mode = what
	goal = int(game.rule("goal")) if mode != PH.Mode.ZOMBIES else 0
	if goal == 0 and mode != PH.Mode.ZOMBIES: # automatic
		goal = PH.tdm_goal(players.size()) if mode == PH.Mode.TDM else PH.ffa_goal(players.size())
	goal = int(Net.args.get("goal", goal))
	_split(players)
	var off := randi()
	for i in players.size():
		_equip(players[i], (i + off) % PropLibrary.HUNTER_MODELS.size())
	print("[PH] fight: %s on %s, %d players (%s)" % [PH.MODE_NAMES[mode], MapBuilder.map_name(game.map_id), players.size(), _sides_text()])
	match mode:
		PH.Mode.ROOM:
			room.begin()
		PH.Mode.BOMB:
			bomb.begin()
		PH.Mode.ZOMBIES:
			horde.begin()
	streaks.begin()
	if mode != PH.Mode.BOMB and mode != PH.Mode.ZOMBIES: # (those two start their own rounds)
		_line_up(players)
		game._set_phase(PH.Phase.HIDING, ready_time())
	_call.rpc(["", "vo_tdm", "vo_ffa", "vo_room", "", ""][mode], "")


func ready_time() -> float:
	return float(Net.args.get("ready-time", PH.FIGHT_READY))


func _sides_text() -> String:
	var r := PackedStringArray()
	var b := PackedStringArray()
	for p in game.all_players():
		if p.team == PH.Team.HUNTER:
			(b if p.side == PH.BLUE else r).append(p.display_name)
	return ", ".join(r) + (" against " + ", ".join(b) if not b.is_empty() else "")


## Two even sides, the practice bots spread over both.
func _split(players: Array) -> void:
	players.shuffle()
	var people := players.filter(func(p: Node) -> bool: return not BotLauncher.is_bot_name(p.display_name))
	var bots := players.filter(func(p: Node) -> bool: return BotLauncher.is_bot_name(p.display_name))
	var n := [0, 0, 0]
	for p in people + bots:
		if not teams():
			p.side = PH.RED if mode == PH.Mode.ZOMBIES else 0
			continue
		var s := PH.RED if n[PH.RED] < n[PH.BLUE] or (n[PH.RED] == n[PH.BLUE] and randf() < 0.5) else PH.BLUE
		if Net.args.has("side"): # test hook: --side=red puts the people on one side
			s = (PH.RED if str(Net.args["side"]) == "red" else PH.BLUE) if p in people else s
		n[s] += 1
		p.side = s


## Everything of a prop hunt round away, and a fresh score.
func _equip(p: Node, look: int) -> void:
	p.prop_id = -1
	p.look = look
	p.team = PH.Team.HUNTER
	p.armed = false
	p.ammo = 0
	p.ak_ammo = 0
	p.reloading = false
	p.scanner_uses = 0
	p.kit = HunterKit.NONE
	p.kit_uses = 0
	p.clones_left = 0
	p.throws_left = 0
	p.better = 0
	p.perks = 0
	p.cash = 0
	p.down = false
	p.score = 0
	p.finds = 0
	p.taunts = 0
	p.deaths = 0
	p.max_health = int(game.rule("health"))


## Everybody at their start: each side in a corner of its own, or all far apart.
func _line_up(players: Array) -> void:
	var space: PhysicsDirectSpaceState3D = game.get_world_3d().direct_space_state
	if teams():
		var pairs := MapBuilder.spawn_pairs(game.map_id)
		var pair: Array = pairs[clampi(int(Net.args.get("spawn-pair", randi() % pairs.size())), 0, pairs.size() - 1)]
		var flip := randi() % 2
		for s: int in [PH.RED, PH.BLUE]:
			var mine := players.filter(func(p: Node) -> bool: return p.side == s)
			var c: Vector3 = pair[(s + flip) % 2]
			var spots := MapBuilder.spawn_spots(space, c, maxi(mine.size(), 1), true)
			for i in mine.size():
				place(mine[i], spots[i], MapBuilder.open_yaw(space, spots[i]), true)
		return
	var all := Array(NavBook.spots(game.map_id))
	all.shuffle()
	var taken: Array = []
	for p in players:
		var best: Vector3 = all[0]
		var far := -1.0
		for at: Vector3 in all:
			var d := 60.0
			for t: Vector3 in taken:
				d = minf(d, at.distance_to(t))
			if d > far:
				far = d
				best = at
		taken.append(best)
		place(p, best, MapBuilder.open_yaw(space, best), true)


## The guns that may turn up in the mode that is on or comes next (WarmUp, Weapons.keep).
func guns_about() -> Array:
	var now: int = mode if mode != 0 else game.mode
	if now == 0:
		return Arsenal.PROP_HUNT
	var want: int = int(game.rule("guns")) if mode != 0 else int(game.now_rules.get("guns", MatchRules.find(now, "guns").get("std", 0))) # (before the fight starts: the coming mode's rule)
	var all: int = Arsenal.BY_RULE[clampi(want, 0, Arsenal.BY_RULE.size() - 1)] if now != PH.Mode.ZOMBIES else -1
	var out: Array = [Arsenal.PISTOL] + ([all] if all >= 0 and all != Arsenal.PISTOL else [])
	if all < 0:
		out += Arsenal.PRIMARY
	for g: int in Arsenal.PROP_HUNT: # (practice before the round, and the Last Stand rifle)
		if not out.has(g):
			out.append(g)
	if now == PH.Mode.ZOMBIES and int(HordePlan.kit(game.map_id).get("wonder", -1)) >= 0: # (1.33.0) the map's wonder weapon
		out.append(int(HordePlan.kit(game.map_id)["wonder"]))
	return out


## Put a player into the fight at `at` (feet + 1 m).
func place(p: Node, at: Vector3, yaw: float, first := false) -> void:
	_kit(p)
	stand(p, at, yaw, first)


## What a new life carries: the match rule's guns, or the class's loadout (Loadouts), or Bomb's bought ones (BuyMenu).
func _kit(p: Node) -> void:
	p.max_health = int(game.rule("health"))
	p.role = -1
	var all: int = Arsenal.BY_RULE[clampi(int(game.rule("guns")), 0, Arsenal.BY_RULE.size() - 1)]
	if all == -1:
		all = int(_picks.get(p.peer_id, Arsenal.AK))
	elif all == -2:
		all = Arsenal.any()
	elif all == -3 and mode != PH.Mode.ZOMBIES:
		var want: Array = _roles.get(p.peer_id, [0, Loadouts.gun(0, 0), Loadouts.SIDEARM[0], Loadouts.NAMES[0]])
		p.role = int(want[0])
		p.max_health = roundi(p.max_health * Loadouts.health(p.role, not Loadouts.NAMES.has(str(want[3]))))
		give(p, int(want[1]), int(want[2]))
		p.spare_a = roundi(p.spare_a * float(Loadouts.AMMO[p.role]))
		p.grenades_left = int(game.rule("grenades")) + int(Loadouts.GRENADES[p.role])
		return
	elif all == -4 and mode == PH.Mode.BOMB:
		bomb.kit(p)
		return
	elif all < 0:
		all = Arsenal.AK
	give(p, all if all != Arsenal.PISTOL else -1, Arsenal.PISTOL)
	p.grenades_left = int(game.rule("grenades"))


func give(p: Node, a: int, b: int) -> void:
	p.gun_a = a
	p.gun_b = b
	p.mag_a = Arsenal.mag(a) if a >= 0 else 0
	p.spare_a = Arsenal.spare(a) if a >= 0 else 0
	p.mag_b = Arsenal.mag(b) if b >= 0 else 0
	p.spare_b = Arsenal.spare(b) if b >= 0 else 0
	var hold := a if a >= 0 else b
	p.weapon = hold
	p.take_guns.rpc_id(p.peer_id, a, b, hold)


func stand(p: Node, at: Vector3, yaw: float, first := false) -> void:
	p.health = p.max_health
	p.reloading = false
	p.down = false
	p.alive = true
	p.shielded = true
	_shield[p.peer_id] = Time.get_ticks_msec() + int(((float(game.rule("shield")) if comes_back() else PH.FIGHT_SHIELD) + (ready_time() if first else 0.0)) * 1000.0)
	_back.erase(p.peer_id)
	_dealt.erase(p.peer_id)
	_hit_ms.erase(p.peer_id)
	_streak[p.peer_id] = 0
	streaks.life(p)
	_load[p.peer_id] = int(_load.get(p.peer_id, 0)) + 1
	_used.append([at, Time.get_ticks_msec()])
	p.reset_to.rpc_id(p.peer_id, at, yaw)


## The best place to come back: not in anybody's sight, not too far from the fight, near friends.
func spawn_spot(p: Node) -> Vector3:
	var now := Time.get_ticks_msec()
	_used = _used.filter(func(u: Array) -> bool: return now - int(u[1]) < 5000)
	_fell = _fell.filter(func(u: Array) -> bool: return now - int(u[1]) < 7000)
	var enemies: Array = []
	var mates: Array = []
	for q in game.all_players():
		if q.alive and q != p and q.team == PH.Team.HUNTER:
			(enemies if foes(p, q) else mates).append(q.global_position)
	var list: Array = []
	for at: Vector3 in NavBook.spots(game.map_id):
		var near := 60.0
		for e: Vector3 in enemies:
			near = minf(near, e.distance_to(at))
		var worth := randf() * 5.0 - absf(near - 28.0) * 0.6 if near < 60.0 else randf() * 5.0
		if near < 10.0:
			worth -= 60.0
		for m: Vector3 in mates:
			var d := m.distance_to(at)
			if d > 3.0 and d < 16.0:
				worth += 2.5
		for u: Array in _used:
			if (u[0] as Vector3).distance_to(at) < 5.0:
				worth -= 20.0
		for u: Array in _fell:
			if (u[0] as Vector3).distance_to(at) < 9.0:
				worth -= 8.0
		if mode == PH.Mode.ROOM:
			worth += room.spawn_worth(p, at)
		list.append([worth, at])
	if list.is_empty():
		return MapBuilder.spawn_pairs(game.map_id)[0][0]
	list.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	for i in mini(list.size(), 16):
		if not _in_sight(list[i][1], enemies):
			return list[i][1]
	return list[0][1]


func _in_sight(at: Vector3, enemies: Array) -> bool:
	var space: PhysicsDirectSpaceState3D = game.get_world_3d().direct_space_state
	for e: Vector3 in enemies:
		if e.distance_to(at) < 45.0 and space.intersect_ray(PhysicsRayQueryParameters3D.create(e + Vector3.UP * 1.5, at + Vector3.UP * 0.5, PH.LAYER_WORLD)).is_empty():
			return true
	return false


## The countdown (the phase before the fight).
func count(delta: float) -> void:
	game.time_left -= delta
	if game.time_left > 0.0:
		return
	var long := float(game.rule("time")) * (1.0 if mode == PH.Mode.BOMB else 60.0) if mode != PH.Mode.ZOMBIES else 0.0
	long = float(Net.args.get("fight-time", long))
	game._set_phase(PH.Phase.HUNTING, long)


## Every frame of the fight.
func tick(delta: float) -> void:
	if _over:
		return
	var now := Time.get_ticks_msec()
	if mode != PH.Mode.ZOMBIES and not (mode == PH.Mode.BOMB and bomb.ticking()):
		game.time_left -= delta
	var returns := mode != PH.Mode.BOMB and mode != PH.Mode.ZOMBIES
	for p in game.all_players():
		if p.team == PH.Team.NONE:
			if returns and not p.away: # somebody new: in they go
				_newcomer(p)
			continue
		if p.shielded and now > int(_shield.get(p.peer_id, 0)):
			p.shielded = false
		if p.alive:
			_mend(p, delta, now)
		elif returns:
			if not _back.has(p.peer_id):
				_back[p.peer_id] = float(game.rule("respawn"))
			_back[p.peer_id] = float(_back[p.peer_id]) - delta
			if float(_back[p.peer_id]) <= 0.0:
				var at := spawn_spot(p)
				place(p, at, MapBuilder.open_yaw(game.get_world_3d().direct_space_state, at))
	streaks.tick(delta)
	match mode:
		PH.Mode.ROOM:
			room.tick(delta)
		PH.Mode.BOMB:
			bomb.tick(delta)
			return
		PH.Mode.ZOMBIES:
			horde.tick(delta)
			return
	if game.time_left <= 0.0:
		_time_up()


## Health comes back when nothing has hit for a while.
func _mend(p: Node, delta: float, now: int) -> void:
	var how := int(game.rule("heal"))
	var soon := how == 2 and mode == PH.Mode.ZOMBIES and horde.classic() # (1.35.1) Zombies, Classic: it comes back soon
	var wait: float = (Horde.CLASSIC_HEAL_WAIT if soon else MatchRules.HEAL_WAIT[how]) * (PH.PERK_FRIEND_HEAL if Perks.has(p.perks, Perks.FRIEND) else 1.0)
	var quick := 1.0
	var medic := _medic_of(p)
	if medic != null: # (a medic, or a friend near one)
		wait *= Loadouts.HEAL_WAIT
		quick = Loadouts.HEAL_RATE
	if how == 0 or p.health >= p.max_health or p.down or now - int(_hit_ms.get(p.peer_id, 0)) < int(wait * 1000.0):
		return
	var owed: float = float(_heal.get(p.peer_id, 0.0)) + float(MatchRules.HEAL_RATE[how]) * quick * delta * p.max_health / 100.0
	if owed >= 5.0: # (in steps: it is synced)
		p.server_heal(int(owed))
		if medic != null and medic != p: # (1.32.0) the medic's work shows: points for every 50 health given back
			var given := int(_patched.get(medic.peer_id, 0)) + int(owed)
			if given >= PH.MEDIC_CREDIT_HP:
				given -= PH.MEDIC_CREDIT_HP
				medic.score += PH.MEDIC_CREDIT
				work[medic.peer_id] = int(work.get(medic.peer_id, 0)) + 5
				_medal.rpc_id(medic.peer_id, "Patched up %s" % p.display_name, PH.MEDIC_CREDIT)
			_patched[medic.peer_id] = given
		owed -= int(owed)
	_heal[p.peer_id] = owed


func _medic_near(p: Node) -> bool:
	return _medic_of(p) != null


## The medic whose healing this player gets: itself, a friend near it, or null.
func _medic_of(p: Node) -> Node:
	if p.role == Loadouts.MEDIC:
		return p
	for q in game.all_players():
		if q != p and q.role == Loadouts.MEDIC and q.alive and not q.down and not foes(p, q) \
				and q.global_position.distance_squared_to(p.global_position) < Loadouts.MEDIC_REACH * Loadouts.MEDIC_REACH:
			return q
	return null


## Joined while the fight runs: no waiting, the smaller side gets them.
func _newcomer(p: Node) -> void:
	var n := [0, 0, 0]
	for q in game.all_players():
		if q.team == PH.Team.HUNTER:
			n[q.side] += 1
	_equip(p, randi() % PropLibrary.HUNTER_MODELS.size())
	p.side = 0 if not teams() else (PH.RED if n[PH.RED] < n[PH.BLUE] or (n[PH.RED] == n[PH.BLUE] and red <= blue) else PH.BLUE)
	var at := spawn_spot(p)
	place(p, at, MapBuilder.open_yaw(game.get_world_3d().direct_space_state, at))
	print("[PH] fight: %s joins%s" % [p.display_name, " " + PH.SIDE_NAMES[p.side] if p.side > 0 else ""])


func _time_up() -> void:
	if teams():
		finish(PH.RED if red > blue else (PH.BLUE if blue > red else 0), 0)
	else:
		var best := leader()
		finish(0, best.peer_id if best != null else 0)


## Free for All: who is in front (null while nobody is).
func leader(other_than: Node = null) -> Node:
	var best: Node = null
	for p in game.all_players():
		if p.team == PH.Team.HUNTER and p != other_than and (best == null or p.finds > best.finds or (p.finds == best.finds and p.deaths < best.deaths)):
			best = p
	return best


## Server: somebody left or sits out.
func check() -> void:
	if not live() and not (mode != 0 and game.phase == PH.Phase.HIDING) or _over:
		return
	var here := {}
	for p in game.all_players():
		if p.team == PH.Team.HUNTER:
			here[p.side] = int(here.get(p.side, 0)) + 1
	if mode == PH.Mode.ZOMBIES:
		if here.is_empty():
			finish(0, 0)
		return
	if teams():
		if not here.has(PH.RED) and not here.has(PH.BLUE):
			finish(0, 0)
		elif not here.has(PH.RED) or not here.has(PH.BLUE):
			finish(PH.RED if here.has(PH.RED) else PH.BLUE, 0, "The other side has left")
	elif int(here.get(0, 0)) < 2:
		var last := leader()
		finish(0, last.peer_id if last != null else 0, "Everybody else has left")


## Server: the fight is over. `side` = the side that won, `who` = the player who won (both 0: nobody).
func finish(side: int, who: int, why := "") -> void:
	if _over:
		return
	_over = true
	var text := "A draw"
	var winner: Node = game.get_player(who) if who != 0 else null
	if side > 0:
		text = "%s wins %d to %d" % [PH.SIDE_NAMES[side], maxi(red, blue) if why == "" else (red if side == PH.RED else blue), mini(red, blue) if why == "" else (blue if side == PH.RED else red)]
	elif winner != null:
		text = "%s wins with %s" % [winner.display_name, PH.plural(winner.finds, "kill")]
	if mode == PH.Mode.ZOMBIES:
		text = horde.result()
	elif why != "":
		text = "%s. %s" % [why, text] if text != "A draw" else why
	var data := _results(text, side, who)
	for p in game.all_players():
		p.shielded = false
		p.reloading = false
		if p.team == PH.Team.HUNTER:
			var won: bool = (side > 0 and p.side == side) or p.peer_id == who
			var w := int(work.get(p.peer_id, 0))
			var worth := Progress.fight_worth(p.finds, p.taunts, w) if mode != PH.Mode.ZOMBIES else Progress.wave_worth(horde.lasted(), w + p.finds * Progress.XP_ZOMBIE)
			game._earned.rpc_id(p.peer_id, Progress.XP_PLAYED + worth + (Progress.XP_WON if won else 0))
			game._record.rpc_id(p.peer_id, {"won": won and mode != PH.Mode.ZOMBIES, "finds": p.finds,
				"wave": horde.lasted() if mode == PH.Mode.ZOMBIES else 0, "map": game.map_id, "level": int(game.rule("level")) if mode == PH.Mode.ZOMBIES else 1})
	game._match_results.rpc(data)
	game.fight_over(text)
	_ended.rpc(side, who, text)
	print("[PH] fight over: %s" % text)


func _results(text: String, side: int, who: int) -> Dictionary:
	var list: Array = game.all_players().filter(func(p: Node) -> bool: return p.team == PH.Team.HUNTER)
	list.sort_custom(func(a: Node, b: Node) -> bool: return a.score > b.score if a.score != b.score else a.deaths < b.deaths)
	var best: Node = null
	for p in list: # the best of the winners
		if best == null and (p.peer_id == who or (side > 0 and p.side == side) or (side == 0 and who == 0)):
			best = p
	if best == null and not list.is_empty():
		best = list[0]
	var d := {"result": text, "mvp": {}, "stats": [], "scores": [], "fight": mode}
	if best != null:
		d["mvp"] = {"name": best.display_name, "score": best.score, "finds": best.finds, "taunts": best.taunts, "deaths": best.deaths, "id": best.peer_id, "form": -1, "shirt": shirt(best)}
	var kills := {}
	var helps := {}
	for p in list:
		kills[p.display_name] = p.finds
		helps[p.display_name] = p.taunts
		d["scores"].append([p.display_name, p.score, p.peer_id, p.side if teams() else 0, p.finds, p.deaths])
	for row: Array in [["Most kills", kills, "kill"], ["Longest streak", _best_streak, "in a row"], ["Best eye", _heads, "headshot"], ["Best helper", helps, "assist"]]:
		var top: Array = game._top_pair(row[1])
		var n := int(top[1])
		d["stats"].append([row[0], top[0], "-" if n <= 0 else ("%d %s" % [n, row[2]] if str(row[2]) == "in a row" else PH.plural(n, row[2]))])
	if float(_far[1]) > 0.0 and mode != PH.Mode.ZOMBIES:
		d["stats"].append(["Longest shot", _far[0], "%d m" % roundi(_far[1])])
	if mode == PH.Mode.ZOMBIES:
		d["stats"] = horde.stats(d["stats"])
	return d


## The lobby again (or the fight was called off).
func stop() -> void:
	mode = 0
	red = 0
	blue = 0
	room.stop()
	bomb.stop()
	horde.stop()
	streaks.stop()
	for p in game.all_players():
		p.side = 0
		p.gun_a = -1
		p.gun_b = -1
		p.mag_a = 0
		p.mag_b = 0
		p.spare_a = 0
		p.spare_b = 0
		p.better = 0
		p.perks = 0
		p.cash = 0
		p.down = false
		p.shielded = false


## Every peer: what a fight leaves behind.
func _tidy() -> void:
	_own.clear()
	room.stop()
	bomb.stop()
	horde.stop()


# ------------------------------------------------------------------ server: shots

func shot(p: Node, origin: Vector3, dir: Vector3, gun: int) -> void:
	if not live() or not p.alive or p.slot_of(gun) < 0 or (p.down and gun != Arsenal.PISTOL):
		return
	var mag: int = p.mag_of(gun)
	if mag <= 0:
		return
	if p.reloading:
		if not Arsenal.by_shell(gun):
			return
		cancel_reload(p) # (the shells that are in are in)
	var g := Arsenal.of(gun)
	var now := Time.get_ticks_msec()
	var double := Perks.has(p.perks, Perks.DOUBLE)
	var many := Arsenal.pellets(gun) > 1
	var cool := float(g["cool"]) * (PH.PERK_DOUBLE_FIRE if double else 1.0)
	var next := int(_next_ms.get([p.peer_id, gun], 0)) # (each gun by itself: the pistol need not wait for the sniper rifle's bolt)
	if now < next - int(minf(PH.SHOT_JITTER_SLACK, cool * 0.5) * 1000.0):
		return
	_next_ms[[p.peer_id, gun]] = maxi(next, now) + int(cool * 1000.0)
	p.set_rounds(gun, mag - (1 if int(game.rule("ammo")) < 2 else 0), p.spare_of(gun))
	p.shielded = false
	_shield.erase(p.peer_id)
	var eye: Vector3 = p.head.global_position
	if origin.distance_to(eye) > PH.MAX_SHOT_ORIGIN_OFFSET:
		origin = eye
	var ways := PackedVector3Array([dir])
	if many:
		ways = _pellets(dir, float(g["hip"]), Arsenal.pellets(gun))
	if double and not g.has("burst"): # two for the price of one
		ways.append_array(_pellets(dir, float(g["hip"]), ways.size()) if many else _pellets(dir, PH.PERK_DOUBLE_WIDE, 2).slice(1))
	var back := rewind(p)
	var ends := PackedVector3Array()
	var normals := PackedVector3Array()
	var stuff := PackedStringArray()
	var struck := {} # victim -> [damage, head, where]
	var beasts := {} # zombie -> the same
	var heads := bool(game.rule("heads")) # only those count
	for way: Vector3 in ways:
		var r := ray(p, origin, way, back)
		ends.append(r["at"])
		normals.append(r["normal"])
		var what := ""
		if r.has("who"):
			var v: Node = r["who"]
			var dist := origin.distance_to(r["at"])
			var head: bool = r["head"] and (not many or dist < 8.0)
			var dmg := Arsenal.damage(gun, dist, head, r["high"], 1.1 if v.crouching and not v.prone else 1.78, p.is_better(gun))
			var s: Array = struck.get_or_add(v, [0, false, r["at"]])
			s[0] += dmg if head or not heads else 0
			s[1] = s[1] or head
			what = "s" if v.shielded else "!" # (1.32.0) a spawn shield shows as one, not as blood
		elif r.has("beast"):
			var id := int(r["beast"])
			var dist := origin.distance_to(r["at"])
			var s: Array = beasts.get_or_add(id, [0, false, r["at"]])
			if r["head"] or not heads:
				s[0] += roundi(Arsenal.damage(gun, dist, r["head"], r["high"], horde.tall(id), p.is_better(gun)) * float(g.get("dead", 1.0)) * (Horde.hit_scale(gun, r["head"]) if horde.classic() else 1.0)) # (1.35.1)
			s[1] = s[1] or r["head"]
			what = "z"
		elif r.has("thing"):
			var c: Object = r["thing"]
			what = game._impact_group(c, r["at"])
			if c is Node and (c.is_in_group("decoy") or c.is_in_group("lookalike")):
				game.tumble.shot(c, r["at"], way * Tumble.BULLET * (0.4 if many else 1.0))
			elif c.has_meta("streak"): # (1.34.0) a drone, a sentry
				streaks.shot_thing(int(c.get_meta("streak")), p, gun, origin.distance_to(r["at"]))
				what = "metal"
		stuff.append(what)
	_fx.rpc(p.peer_id, gun, ends, normals, stuff)
	if horde.quest != null and horde._on():
		horde.quest.shot(p, origin, ends) # (1.33.0, Harbor) the shooting gallery's targets
	for v: Node in struck:
		var s: Array = struck[v]
		hurt(v, p, s[0], {"gun": gun, "head": s[1], "at": s[2], "dir": dir, "power": float(g["power"]), "far": origin.distance_to(s[2])})
	for id: int in beasts:
		var s: Array = beasts[id]
		horde.hurt(id, p, s[0], s[1], s[2], dir, float(g["power"]), gun)
	if g.has("burst"):
		_burst(p, ends[0] - dir * 0.12, gun, struck.keys(), beasts.keys())
	if mode == PH.Mode.ZOMBIES and Arsenal.wonder(gun): # (1.33.0) what a wonder weapon does besides
		horde.wonder(p, origin, dir, ends[0], gun, beasts.keys())


## The ray gun's shot goes off where it lands: everybody near has their share, whoever it hit has had theirs.
func _burst(p: Node, at: Vector3, gun: int, had: Array, dead: Array) -> void:
	var g := Arsenal.of(gun)
	var b: Array = g["burst"]
	var times := 2.0 if p.is_better(gun) else 1.0
	for q in game.all_players():
		if not q.alive or had.has(q) or (q != p and not hurts(p, q)) or (q == p and Perks.has(p.perks, Perks.BOOM)):
			continue
		var middle: Vector3 = q.global_position + Vector3.UP * (0.6 if q.crouching else 0.95)
		var d := maxf(at.distance_to(middle) - 0.35, 0.0)
		if d < float(b[0]) and game._blast_reaches(at, [middle, middle + Vector3.UP * 0.6, middle - Vector3.UP * 0.5], null):
			hurt(q, p, roundi(lerpf(float(b[1]), float(b[2]), d / float(b[0])) * times), {"gun": gun, "dir": (middle - at).normalized(), "power": 0.8, "at": middle, "how": "blast", "far": p.global_position.distance_to(middle)})
	if mode == PH.Mode.ZOMBIES:
		horde.burst(at, p, float(b[0]), float(b[1]) * float(g.get("dead", 1.0)) * times * (Horde.hit_scale(gun, false) if horde.classic() else 1.0), gun, dead)


## Where the pellets of one shot go (the first one is dead on).
static func _pellets(dir: Vector3, spread: float, n: int) -> PackedVector3Array:
	var b := Basis.looking_at(dir, Vector3.UP if absf(dir.y) < 0.99 else Vector3.RIGHT)
	var out := PackedVector3Array([dir])
	var turn := randf() * TAU
	for i in n - 1: # two rings: never all in one corner
		var a := turn + TAU * i / (n - 1)
		var r := tan(deg_to_rad(spread)) * (randf_range(0.30, 0.55) if i % 2 == 0 else randf_range(0.65, 1.0))
		out.append((dir + b.x * cos(a) * r + b.y * sin(a) * r).normalized())
	return out


## Where everybody `p` may hurt was when they saw them: [[player, feet, crouched]].
func rewind(p: Node) -> Array:
	var ms := 0
	if game._lag_comp and p.peer_id != multiplayer.get_unique_id():
		ms = PH.lag_rewind_ms(Net.peer_rtt_ms(p.peer_id) + int(Net.args.get("lag-comp-assume", 0)))
	var t := Time.get_ticks_msec() - ms
	var out: Array = []
	for q in game.all_players():
		if not q.alive or not hurts(p, q):
			continue
		var at: Vector3 = q.global_position
		var turn: float = q.collision.rotation.y
		if ms > 0:
			var h: Array = game._history_at(q.peer_id, t)
			if not h.is_empty():
				at = h[1]
				turn = h[2]
		out.append([q, at, q.crouching, q.prone, turn])
	if mode == PH.Mode.ZOMBIES:
		horde.rewind(ms)
	return out


## One bullet: {"at", "normal"} and "who" + "head" + "high", "beast" + the same, or "thing" (nothing of it: into the sky).
func ray(p: Node, from: Vector3, dir: Vector3, back: Array, reach := PH.SHOT_RANGE) -> Dictionary:
	var hit := HitShape.cast(game.get_world_3d().direct_space_state, from, from + dir * reach, PH.LAYER_WORLD | PH.LAYER_SHOTS, [p.get_rid()])
	var best := reach
	var out := {"at": from + dir * reach, "normal": -dir}
	if not hit.is_empty():
		best = from.distance_to(hit["position"])
		out = {"at": hit["position"], "normal": hit["normal"], "thing": hit["collider"]}
	for b: Array in back:
		var r := LagComp.ray_body(from, dir, b[1], b[2], b.size() > 4 and bool(b[3]), float(b[4]) if b.size() > 4 else 0.0)
		if not r.is_empty() and float(r[0]) < best:
			best = r[0]
			out = {"at": from + dir * best, "normal": -dir, "who": b[0], "head": r[1], "high": r[2]}
	if mode == PH.Mode.ZOMBIES:
		var z := horde.ray(from, dir, best)
		if not z.is_empty():
			out = {"at": from + dir * float(z[0]), "normal": -dir, "beast": z[1], "head": z[2], "high": z[3]}
	return out


## Server: `v` loses health to `by` (null = nobody in particular). True = that was it.
func hurt(v: Node, by: Node, amount: int, how: Dictionary) -> bool:
	if not live() or not v.alive or v.shielded or v.down or amount <= 0 or game.phase != PH.Phase.HUNTING or (mode == PH.Mode.BOMB and bomb.pause):
		return false
	var now := Time.get_ticks_msec()
	_hit_ms[v.peer_id] = now
	_heal[v.peer_id] = 0.0
	if by != null and by != v:
		var d: Dictionary = _dealt.get_or_add(v.peer_id, {})
		var had: Array = d.get(by.peer_id, [0, 0])
		d[by.peer_id] = [int(had[0]) + mini(amount, v.health), now]
	_struck.rpc_id(v.peer_id, how.get("dir", Vector3.ZERO), amount)
	if mode == PH.Mode.ZOMBIES and v.health - amount <= 0:
		v.health = 0
		horde.knocked(v)
		return true
	if mode == PH.Mode.BOMB and v.armor > 0 and (not bool(how.get("head", false)) or v.gear & BuyMenu.HELMET): # the vest (BuyMenu)
		var stops := mini(amount - roundi(amount * BuyMenu.pen(int(how.get("gun", -1)))), v.armor * 2)
		v.armor = maxi(v.armor - ceili(stops * BuyMenu.WEAR), 0)
		amount = maxi(amount - stops, 1)
	if streaks.on(): # (1.35.0) a Shield Drone takes its share
		amount = maxi(streaks.soak(v, amount, how), 1)
	var dead: bool = v.server_damage(amount)
	if by != null and by != v:
		_mark.rpc_id(by.peer_id, (2 if dead else 0) + int(bool(how.get("head", false))))
	if dead:
		_down_for_good(v, by, how, now)
	return dead


func _down_for_good(v: Node, by: Node, how: Dictionary, now: int) -> void:
	v.reloading = false
	v.shielded = false
	_back[v.peer_id] = float(game.rule("respawn")) if comes_back() else 0.0
	_fell.append([v.global_position, now])
	var gun := int(how.get("gun", -1))
	var head := bool(how.get("head", false))
	var mine: bool = by != null and by != v
	var mate: bool = mine and not foes(by, v)
	_slain.rpc(v.peer_id, by.peer_id if by != null else 0, gun, head, how.get("at", v.global_position + Vector3.UP), how.get("dir", Vector3.ZERO), float(how.get("power", 0.4)), str(how.get("how", "bullet")))
	print("[PH] %s %s %s (%s%s)" % [by.display_name if by != null else "something", "shot" if mine else "got", v.display_name, how_text(gun), ", head" if head else ""])
	var ended := int(_streak.get(v.peer_id, 0))
	_streak[v.peer_id] = 0
	if mine:
		game._send_kill_cam(v, by.peer_id, v.global_position, how_text(gun))
		if not mate and mode != PH.Mode.ZOMBIES:
			game.play.note_fight_kill(by, v, how_text(gun), head, float(how.get("far", by.global_position.distance_to(v.global_position))))
		if mate:
			by.score = maxi(by.score - 100, 0)
			_streak[by.peer_id] = 0
			_medal.rpc_id(by.peer_id, "That was one of yours", -100)
		else:
			_credit(by, v, how, ended, now)
			if mode == PH.Mode.ROOM and room.spot >= 0: # (1.32.0) the fight over the room pays
				var up := Vector3.UP * 0.3
				var what := "Room cleared" if RoomFight.inside(game.map_id, room.spot, v.global_position + up) else \
					("Room defended" if RoomFight.inside(game.map_id, room.spot, by.global_position + up) else "")
				if what != "":
					by.score += RoomFight.HILL_KILL
					_medal.rpc_id(by.peer_id, what, RoomFight.HILL_KILL)
	for id: int in _dealt.get(v.peer_id, {}): # who helped
		var d: Array = _dealt[v.peer_id][id]
		var q: Node = game.get_player(id)
		if q == null or (by != null and id == by.peer_id) or not foes(q, v) or int(d[0]) < PH.FIGHT_ASSIST or now - int(d[1]) > int(PH.FIGHT_ASSIST_TIME * 1000.0):
			continue
		q.taunts += 1
		q.score += 50
		_medal.rpc_id(id, "Assist", 50)
	_dealt.erase(v.peer_id)
	if mode == PH.Mode.TDM and mine and not mate:
		if by.side == PH.RED:
			red += 1
		else:
			blue += 1
		_near_the_end(maxi(red, blue))
		if maxi(red, blue) >= goal:
			finish(PH.RED if red > blue else PH.BLUE, 0)
	elif mode == PH.Mode.FFA and mine:
		_near_the_end(by.finds)
		if by.finds >= goal:
			finish(0, by.peer_id)
	elif mode == PH.Mode.BOMB:
		bomb.lost(v)


func _near_the_end(n: int) -> void:
	if not _nearly and n >= goal - 5 and n < goal and goal > 8:
		_nearly = true
		_call.rpc("vo_nearly", "")


static func how_text(gun: int) -> String:
	if gun <= Streaks.BY and gun > Streaks.BY - Streaks.COUNT:
		return Streaks.NAMES[Streaks.BY - gun]
	return Arsenal.gun_name(gun) if gun >= 0 else ["something", "grenade", "gun butt", "bomb"][clampi(-gun - 1, 0, 3)]


const BY_GRENADE := -2
const BY_BASH := -3
const BY_BOMB := -4


## Points and praise for a kill.
func _credit(by: Node, v: Node, how: Dictionary, ended: int, now: int) -> void:
	by.finds += 1
	var points := 100
	var words := PackedStringArray()
	var gun := int(how.get("gun", -1))
	if bool(how.get("head", false)):
		points += 25
		_heads[by.display_name] = int(_heads.get(by.display_name, 0)) + 1
		words.append("Headshot")
	var far := float(how.get("far", 0.0))
	if far > float(_far[1]):
		_far = [by.display_name, far]
	if far > 32.0:
		points += 25
		words.append("Long shot, %d m" % roundi(far))
	if gun == BY_BASH:
		points += 50
		words.append("Bashed")
	if not _first:
		_first = true
		points += 50
		words.append("First one down")
	var m: Array = _multi.get(by.peer_id, [0, 0])
	m = [int(m[0]) + 1 if now - int(m[1]) < int(PH.FIGHT_MULTI * 1000.0) else 1, now]
	_multi[by.peer_id] = m
	if int(m[0]) >= 2:
		points += 50 * mini(int(m[0]) - 1, 4)
		words.append(["Double kill", "Triple kill", "Four in a row", "Five in a row", "Unbelievable"][mini(int(m[0]) - 2, 4)])
	var run := int(_streak.get(by.peer_id, 0)) + 1
	_streak[by.peer_id] = run
	_best_streak[by.display_name] = maxi(int(_best_streak.get(by.display_name, 0)), run)
	if run % 5 == 0:
		game._feed.rpc("%s is on a roll: %d without going down" % [by.display_name, run])
	if ended >= 5:
		points += 50
		words.append("Streak stopped")
	if by.health <= 25 and by.alive:
		words.append("Close call")
	if mode == PH.Mode.BOMB and bomb.buying() and foes(by, v): # kills pay (BuyMenu)
		var money := BuyMenu.kill_pay(gun)
		BuyMenu.pay(by, money)
		words.append("+$%d" % money)
	by.score += points
	_medal.rpc_id(by.peer_id, "\n".join(words), points)


## Server: a blow with the gun.
func bash(p: Node) -> void:
	var now := Time.get_ticks_msec()
	if not live() or not p.alive or p.down or now < int(_next_bash.get(p.peer_id, 0)):
		return
	_next_bash[p.peer_id] = now + int(PH.BASH_EVERY * 850.0)
	p.shielded = false
	cancel_reload(p)
	var eye: Vector3 = p.head.global_position
	var way: Vector3 = -p.head.global_basis.z
	_bashed.rpc(p.peer_id)
	var best: Node = null
	var near := PH.BASH_RANGE
	for b: Array in rewind(p):
		var to: Vector3 = (b[1] as Vector3) + Vector3.UP * (0.7 if b[2] else 1.2) - eye
		var d := Vector2(to.x, to.z).length()
		if d < near and absf(to.y) < 1.4 and (d < 0.6 or Vector2(to.x, to.z).normalized().dot(Vector2(way.x, way.z).normalized()) > 0.62):
			if game.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(eye, eye + to, PH.LAYER_WORLD)).is_empty():
				near = d
				best = b[0]
	if best != null:
		var behind: bool = (-best.model.global_basis.z).dot(way) > 0.45
		hurt(best, p, best.max_health if behind else PH.BASH_DAMAGE, {"gun": BY_BASH, "dir": way, "power": 0.5, "at": best.global_position + Vector3.UP * 1.2})
	if mode == PH.Mode.ZOMBIES:
		horde.bashed(p, eye, way)


## Server: a grenade went off at `pos`.
func blast(pos: Vector3, by: Node) -> void:
	game.tumble.blast(pos)
	if not live():
		return
	for q in game.all_players():
		if not q.alive or by == null or (q != by and not hurts(by, q)):
			continue
		var middle: Vector3 = q.global_position + Vector3.UP * (0.6 if q.crouching else 0.95)
		var d := maxf(pos.distance_to(middle) - 0.3, 0.0)
		if d > PH.FIGHT_GRENADE_RADIUS or not game._blast_reaches(pos, [middle, middle + Vector3.UP * 0.6, middle - Vector3.UP * 0.5], null):
			continue
		var dmg := lerpf(PH.FIGHT_GRENADE_DAMAGE, PH.FIGHT_GRENADE_EDGE, clampf((d - PH.FIGHT_GRENADE_NEAR) / (PH.FIGHT_GRENADE_RADIUS - PH.FIGHT_GRENADE_NEAR), 0.0, 1.0))
		if q == by:
			if Perks.has(q.perks, Perks.BOOM):
				continue
			dmg *= 0.6 if mode != PH.Mode.ZOMBIES else 0.25
		hurt(q, by, roundi(dmg), {"gun": BY_GRENADE, "dir": (middle - pos).normalized(), "power": 1.0, "how": "blast"})
	if streaks.on():
		streaks.blast_things(pos, by, PH.FIGHT_GRENADE_RADIUS, PH.FIGHT_GRENADE_DAMAGE * 1.5)
	if mode == PH.Mode.ZOMBIES:
		horde.blast(pos, by)


# ------------------------------------------------------------------ server: reloading, choosing

func start_reload(p: Node) -> void:
	if mode == 0 or not p.alive or p.reloading or (game.phase != PH.Phase.HIDING and game.phase != PH.Phase.HUNTING):
		return
	var gun: int = p.weapon
	if p.slot_of(gun) < 0 or p.mag_of(gun) >= p.mag_full(gun) or p.spare_of(gun) <= 0:
		return
	if mode == PH.Mode.ZOMBIES and p.mag_of(gun) == 0 and Perks.has(p.perks, Perks.STATIC): # (1.33.0) Static Soda
		horde.static_zap(p)
	p.reloading = true
	var seq := int(_load.get(p.peer_id, 0)) + 1
	_load[p.peer_id] = seq
	get_tree().create_timer(p.reload_takes() * (1.0 if not Arsenal.by_shell(gun) else 1.15)).timeout.connect(_loaded.bind(p.peer_id, gun, seq))


func cancel_reload(p: Node) -> void:
	if p.reloading:
		_load[p.peer_id] = int(_load.get(p.peer_id, 0)) + 1
		p.reloading = false


func _loaded(id: int, gun: int, seq: int) -> void:
	var p: Node = game.get_player(id)
	if p == null or seq != int(_load.get(id, 0)) or not p.alive or p.slot_of(gun) < 0:
		return
	var mag: int = p.mag_of(gun)
	var spare: int = p.spare_of(gun)
	var one := Arsenal.by_shell(gun)
	var take := mini(p.mag_full(gun) - mag, spare) if not one else mini(1, spare)
	p.set_rounds(gun, mag + take, spare - (take if int(game.rule("ammo")) == 0 else 0))
	if one and mag + take < p.mag_full(gun) and spare - take > 0:
		get_tree().create_timer(p.reload_takes()).timeout.connect(_loaded.bind(id, gun, seq))
		return
	p.reloading = false


## Owner: this gun, please (for the next life, or right away during the countdown).
func ask_gun(gun: int) -> void:
	_want_gun.rpc_id(1, gun)


@rpc("any_peer", "call_local", "reliable")
func _want_gun(gun: int) -> void:
	if not multiplayer.is_server() or not gun in Arsenal.PRIMARY or (mode != 0 and mode != PH.Mode.ZOMBIES and int(game.rule("guns")) != 0):
		return
	var id := multiplayer.get_remote_sender_id()
	_picks[id] = gun
	var p: Node = game.get_player(id)
	if p != null and p.alive and mode != 0 and mode != PH.Mode.ZOMBIES and game.phase == PH.Phase.HIDING and p.team == PH.Team.HUNTER:
		give(p, gun, Arsenal.PISTOL)


## Owner: this class (Loadouts) and which of its guns, for the next life (or right away during the countdown).
func ask_role(role: int, which: int) -> void:
	_want_role.rpc_id(1, role, which)


@rpc("any_peer", "call_local", "reliable")
func _want_role(role: int, which: int) -> void:
	if not multiplayer.is_server() or not Loadouts.valid(role) or not Loadouts.on(game):
		return
	var id := multiplayer.get_remote_sender_id()
	_take_role(id, [role, Loadouts.gun(role, which), Loadouts.SIDEARM[role], Loadouts.NAMES[role]])


## Owner: a custom class of one's own for the next life (Settings.custom_classes).
func ask_custom(c: Array) -> void:
	_want_custom.rpc_id(1, str(c[0]), int(c[1]), int(c[2]), int(c[3]))


@rpc("any_peer", "call_local", "reliable")
func _want_custom(named: String, gun: int, side: int, knack: int) -> void:
	if not multiplayer.is_server() or not Loadouts.on(game) or not Loadouts.custom_ok([named, gun, side, knack]):
		return
	var clean := named.strip_edges().left(16).strip_escapes()
	_take_role(multiplayer.get_remote_sender_id(), [knack, gun, side, clean if clean != "" else "Custom"])


func _take_role(id: int, want: Array) -> void:
	_roles[id] = want
	var p: Node = game.get_player(id)
	if p != null and p.alive and game.phase == PH.Phase.HIDING and p.team == PH.Team.HUNTER:
		_kit(p)
		p.health = p.max_health
		print("[PH] fight: %s is a %s with the %s" % [p.display_name, str(want[3]), Arsenal.gun_name(p.gun_a)])


## Owner: the use key went down (buying, planting, helping: the mode knows).
func use_pressed(p: Node) -> void:
	if mode == PH.Mode.ZOMBIES:
		horde.use_pressed(p)


# ------------------------------------------------------------------ what everybody sees and hears

## Our own shot, at once: flash, noise, the streak and what it does to the map (game.own_shot, for all the guns).
func own_shot(p: Node, origin: Vector3, dir: Vector3) -> void:
	var gun: int = p.weapon
	var big := loud(gun)
	var muzzle: Vector3 = p.muzzle_position()
	game._gun_sound(str(Arsenal.of(gun)["sound"]), origin, LOUD[gun])
	_zap(p, gun, origin)
	game._flash_close(muzzle, dir, big, p.ads_amount())
	var shown := false
	if mode == PH.Mode.ZOMBIES:
		horde.look()
	if Arsenal.pellets(gun) == 1:
		var r := ray(p, origin, dir, [])
		_trail(p, muzzle, r["at"], gun)
		var near_one := false
		for q in game.all_players(): # (the server will say whether that was somebody)
			if q.alive and foes(p, q) and not LagComp.ray_body(origin, dir, q.global_position, q.crouching, q.prone, q.collision.rotation.y, 1.15).is_empty():
				near_one = true
		if Arsenal.is_ray(gun):
			GunFx.ray_burst(game, r["at"], r["normal"], ray_color(gun, p.is_better(gun)), muzzle.distance_to(r["at"]) / GunFx.RAY_SPEED, gun)
		elif r.has("thing") and not near_one:
			shown = true
			GunFx.impact(game, r["at"], r["normal"], game._impact_group(r["thing"], r["at"]))
	_own.append([Time.get_ticks_msec(), shown])


static var LOUD: Array = GunBook.part("SHOT", "loud")
static var TRACER: Array = GunBook.part("SHOT", "tracer")
const RAY_BETTER := Color(1.0, 0.25, 0.20) # the ray gun after the workbench
## (1.33.0) The wonder weapons out of the forge: Tempest Sovereign, Absolute Zero, Maelstrom.


## The colour of a ray gun's light (the forged one's is its own). (1.33.0: kept in Arsenal, which the first-person gun may use)
static func ray_color(gun: int, better: bool) -> Color:
	return Arsenal.ray_color(gun, better)
var _zapped := {} # peer -> ms: when a gun of theirs out of the forge last crackled


## A gun out of the forge crackles with its shots (not with every one of a fast gun: that would be one long hiss).
func _zap(p: Node, gun: int, at: Vector3) -> void:
	if not p.is_better(gun) or Time.get_ticks_msec() - int(_zapped.get(p.peer_id, -1000)) < 140:
		return
	_zapped[p.peer_id] = Time.get_ticks_msec()
	Sfx.play_at(game, "forged_zap", at, LOUD[gun] - 8.0, 5.0)


## A shot that is seen and heard more than most.
static func loud(gun: int) -> bool:
	return float(Arsenal.of(gun)["power"]) >= 0.55


## What flies from the muzzle to where it hits.
func _trail(p: Node, from: Vector3, to: Vector3, gun: int) -> void:
	if Arsenal.is_ray(gun):
		GunFx.ray(game, from, to, ray_color(gun, p.is_better(gun)), gun)
		return
	var slow := gun == Arsenal.SNIPER
	Fx.tracer(game, from, to, TRACER[gun], 0.02 if slow else (0.008 if Arsenal.pellets(gun) > 1 else 0.011), 0.5 if slow else 0.0)


@rpc("authority", "call_local", "unreliable")
func _fx(id: int, gun: int, ends: PackedVector3Array, normals: PackedVector3Array, stuff: PackedStringArray) -> void:
	var p: Node = game.get_player(id)
	if p == null or ends.is_empty():
		return
	game._log_shot(id, p.head.global_position, ends[0], "!" in stuff)
	streaks.fired(id) # (1.34.0) a dot on the enemy's map for a moment
	var many := Arsenal.pellets(gun) > 1
	game.play.saw("shot", [id, ends[0], Array(ends) if many else [], gun])
	if DisplayServer.get_name() == "headless":
		return
	var eye: Vector3 = p.head.global_position
	var big := loud(gun)
	var ours := false
	var shown := false
	if p.is_multiplayer_authority():
		while not _own.is_empty() and Time.get_ticks_msec() - int(_own[0][0]) > 1500:
			_own.pop_front()
		if not _own.is_empty():
			ours = true
			shown = _own.pop_front()[1]
	var from: Vector3 = p.muzzle_position()
	p.gun_fired()
	if not ours:
		game._gun_sound(str(Arsenal.of(gun)["sound"]), eye, LOUD[gun])
		_zap(p, gun, eye)
		p.work_sound()
		if not Arsenal.is_ray(gun): # (no powder in that one)
			Fx.muzzle_flash(game, from, (ends[0] - from).normalized(), 0.42 if big else 0.3, big)
			game._gun_smoke(from, 6 if big else 2)
			if gun != Arsenal.MAGNUM: # (its cases stay in the cylinder)
				game._eject_casing(p, Color(0.72, 0.16, 0.12) if many else Color(0.85, 0.66, 0.3), 0.4, many)
		_flyby(eye, ends[0])
	for i in ends.size():
		if not ours or many or i > 0:
			_trail(p, from, ends[i], gun)
		if Arsenal.is_ray(gun) and not ours:
			GunFx.ray_burst(game, ends[i], normals[i], ray_color(gun, p.is_better(gun)), from.distance_to(ends[i]) / GunFx.RAY_SPEED, gun)
		MapSounds.shot(game, eye, ends[i])
		var what := stuff[i]
		if what == "s":
			if i == 0 or not many:
				_shield_hit(ends[i], normals[i])
		elif what == "!" or what == "z":
			_flesh(ends[i], normals[i], what == "z", i == 0)
			if what == "z":
				horde.struck_at(ends[i], -normals[i])
		elif what != "" and not Arsenal.is_ray(gun) and (not shown or i > 0):
			GunFx.impact(game, ends[i], normals[i], what, i == 0)


## A bullet hit somebody: fluff and a little red, or green from something that should not be walking.
func _flesh(at: Vector3, back: Vector3, beast: bool, loud: bool) -> void:
	if loud:
		Sfx.play_at(game, "flesh", at, -4.0)
	var c := Color(0.30, 0.42, 0.10) if beast else Color(0.55, 0.06, 0.05)
	Fx.emit(game, at, Fx.bit_mesh("chip"), {"amount": 7 if beast else 5, "life": 0.45, "dir": back, "spread": 42.0, "vel": Vector2(1.4, 4.2),
		"ramp": [c, Color(c, 0.0)]})
	Fx.smoke(game, at + back * 0.05, 2, 0.10, Color(c.lightened(0.15), 0.35), 0.4, 0.15, 0.8)


## A bullet hit somebody still under the spawn shield (1.32.0): a bright shimmer and a ping, nothing red.
func _shield_hit(at: Vector3, back: Vector3) -> void:
	Sfx.play_at(game, "impact_metal", at, -6.0)
	Fx.ring(game, at + back * 0.04, Color(UiTheme.FLUORO, 0.8), 0.35, 0.22, 0.05)
	Fx.emit(game, at, Fx.bit_mesh("spark"), {"amount": 6, "life": 0.25, "dir": back, "spread": 60.0, "vel": Vector2(1.5, 3.5),
		"ramp": [Color(0.75, 1.0, 0.45), Color(0.75, 1.0, 0.45, 0.0)]})


## A bullet that goes past our head can be heard.
func _flyby(from: Vector3, to: Vector3) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var at := Geometry3D.get_closest_point_to_segment(cam.global_position, from, to)
	var d := at.distance_to(cam.global_position)
	if d < 1.8 and d > 0.05 and at.distance_to(from) > 4.0 and at.distance_to(to) > 0.6:
		Sfx.play_at(game, "bullet_crack", at, -9.0)


## To who hit somebody. 0 hit, 1 the head, 2 that was it, 3 by the head.
@rpc("authority", "call_local", "reliable")
func _mark(kind: int) -> void:
	if kind <= 1 and mode == PH.Mode.ZOMBIES and horde.classic(): # (1.35.1) Classic: a hit on the dead shows nothing, a faint tick
		Sfx.play_ui(game, "hit", -17.0)
		return
	if game.hud:
		game.hud.fight.mark(kind)
	match kind:
		0:
			Sfx.play_ui(game, "hit", -5.0)
		1:
			Sfx.play_ui(game, "headshot", -5.0)
		2:
			Sfx.play_ui(game, "kill", -3.0)
		3:
			Sfx.play_ui(game, "headshot_kill", -2.0)


## To who was hit: `dir` is the way it flew.
@rpc("authority", "call_local", "reliable")
func _struck(dir: Vector3, amount: int) -> void:
	if game.hud:
		if dir.length_squared() > 0.01:
			game.hud.damage_from(-dir)
		game.hud.flash("hurt")
	Sfx.play_ui(game, "hurt", -8.0)
	var me: Node = game.local_player()
	if me:
		me.add_camera_shake(PH.HIT_SHAKE_DEG * clampf(amount / 40.0, 0.35, 1.2), 0.14)


@rpc("authority", "call_local", "reliable")
func _slain(id: int, by: int, gun: int, head: bool, at: Vector3, dir: Vector3, power: float, how: String) -> void:
	var v: Node = game.get_player(id)
	if v == null:
		return
	Sfx.play_at(game, "die", v.global_position + Vector3.UP * 0.5)
	game.play.saw("death", [id, v.global_position, dir, power, at, how])
	v.death_show(v.global_position, dir, power, at, how)
	if game.hud:
		game.hud.fight.slain(game.get_player(by), v, gun, head)


@rpc("authority", "call_local", "reliable")
func _medal(words: String, points: int) -> void:
	if game.hud:
		game.hud.fight.medal(words, points)


@rpc("authority", "call_local", "unreliable")
func _bashed(id: int) -> void:
	var p: Node = game.get_player(id)
	if p == null:
		return
	if not p.is_multiplayer_authority():
		Sfx.play_at(game, "z_claw", p.global_position + Vector3.UP * 1.3, -10.0)
		if p.body != null:
			p.body.bash()


## Server -> everyone: the announcer, and a line across the screen.
@rpc("authority", "call_local", "reliable")
func _call(voice: String, line: String, color := Color.WHITE) -> void:
	if game.hud == null:
		return
	if voice != "":
		Sfx.play_voice(game, voice, 0.2)
	if line != "":
		game.hud.fight.banner(line, color)


@rpc("authority", "call_local", "reliable")
func _ended(side: int, who: int, text: String) -> void:
	var me: Node = game.local_player()
	if game.hud == null or me == null:
		return
	if mode == PH.Mode.ZOMBIES and side > 0: # (as many waves as they set out to)
		Sfx.play_ui(game, "win", -6.0)
		game.hud.fight.ended("You made it", text + horde.record(), UiTheme.GREEN)
		return
	if mode == PH.Mode.ZOMBIES:
		Sfx.play_voice(game, "vo_zz_exfil_fail" if horde.hold > 0 else "vo_zz_over", 0.3) # (1.33.1: lost at the pickup, its own line)
		Sfx.play_ui(game, "lose", -7.0)
		game.hud.fight.ended("Overrun", text + horde.record(), UiTheme.RED)
		return
	var won: bool = (side > 0 and me.side == side) or who == me.peer_id
	var winner: Node = game.get_player(who) if who != 0 else null
	var title := "A draw" if side == 0 and who == 0 else ("You win!" if won else ("%s wins" % (PH.SIDE_NAMES[side] if side > 0 else winner.display_name if winner != null else "Nobody")))
	game.hud.fight.ended(title, text, UiTheme.GREEN if won else (PH.SIDE_COLORS[side].darkened(0.2) if side > 0 else UiTheme.INK))
	Sfx.play_ui(game, "win" if won else "lose", -7.0)
	if side > 0:
		Sfx.play_voice(game, "vo_red_wins" if side == PH.RED else "vo_blue_wins", 0.4)
	elif who == 0:
		Sfx.play_voice(game, "vo_draw", 0.4)
	if me.alive:
		me.put_gun_away(true)
