class_name BombFight
extends Node3D
## Bomb (1.30.0): one side brings a bomb to one of two places and arms it, the other side stops them or makes it safe again.
## One life for each round; the sides change over after five rounds; first to six (1.32.0: three and four were too short for
## the money to ever reach a rifle twice). At five all everybody gets a full buy for the last round. The server decides, every
## screen draws the two marked places and the bomb itself. A child of Firefight.

const GOAL := 6
const SWAP := 5 # rounds until the sides change over
const TIME := 100.0 # s to get the bomb down
const FUSE := 40.0
const ARM := 3.2 # s to plant it...
const CUT := 6.0 # ...and to make it safe
const PAUSE := 5.5 # s between two rounds
const ZONE := 2.3 # m around the marked spot
const REACH := 1.9 # m from the bomb to work on it
const PICK_UP := 1.3
const BLAST := 15.0
const SNIP_HEARD := 11.0 # m: the attackers hear wire being cut this near the bomb (1.32.0: they no longer see it through walls)
const SYNCED := ["Fight/Bomb:round_no", "Fight/Bomb:attack", "Fight/Bomb:state", "Fight/Bomb:carrier", "Fight/Bomb:lies", "Fight/Bomb:busy",
	"Fight/Bomb:share", "Fight/Bomb:pause"]

enum {CARRIED, DROPPED, PLANTED, SAFE, GONE}

## For each map: where the attackers start, where the defenders start, then the two marked places [room, spot].
const PLACES := [
	[Vector3(-7.5, 1, 24.5), Vector3(6.5, 1, -11.5), ["Storage room", Vector3(-12.3, 0, -19.8)], ["Loading dock", Vector3(24.7, 0, -1.3)]],
	[Vector3(0, 1, -20), Vector3(-5, 1, 12), ["Break room", Vector3(-20.8, 0, 13.7)], ["IT office", Vector3(16.7, 0, 11.7)]],
	[Vector3(-21.5, 1, -17.5), Vector3(-1.5, 1, -11.5), ["Living room", Vector3(3.8, 0, -2.8)], ["Garage", Vector3(-0.3, 0, 13.7)]],
	[Vector3(0, 1, 21.8), Vector3(2, 1, -14), ["Storage room", Vector3(-16.3, 0, -12.8)], ["Bakery & deli", Vector3(17.0, 0, -6.0)]], # (1.32.0: was by the doors at 18.2, 5.2, which the attackers reached first)
	[Vector3(-23.5, 1, -1.5), Vector3(10, 1, 7), ["Rose garden", Vector3(12.8, 0, -7.7)], ["Sports court", Vector3(23.3, 0, 12.2)]],
	[Vector3(20.5, 1, 0.5), Vector3(-14.5, 1, 0), ["Classroom A", Vector3(-15.5, 0, -12.0)], ["Cafeteria", Vector3(-11.8, 0, 10.7)]],
	# (1.33.0) maps 6-8 are Zombies maps (no Bomb in the menus: these rows only keep the numbers in step, for --map tests)
	[Vector3(0, 1, 16), Vector3(0, 1, 16), ["Front hall", Vector3(1.5, 0, 16)], ["Front hall", Vector3(-1.5, 0, 16)]],
	[Vector3(0, 1, 15), Vector3(0, 1, 15), ["Concourse", Vector3(1.5, 0, 15)], ["Concourse", Vector3(-1.5, 0, 15)]],
	[Vector3(0, 1, 31), Vector3(0, 1, 31), ["Gatehouse", Vector3(1.5, 0, 31)], ["Gatehouse", Vector3(-1.5, 0, 31)]],
	[Vector3(0, 1, 32), Vector3(0, 1, -29), ["Customs Warehouse", Vector3(-31.0, 0, -20.0)], ["Fuel Pier", Vector3(31.0, 0, -20.0)]],
	[Vector3(0, 1, 32), Vector3(0, 1, -31), ["Fountain Square", Vector3(-25.0, 0, -16.0)], ["Market Courtyard", Vector3(25.0, 0, -16.0)]],
	[Vector3(-30, 1, -24), Vector3(30, 1, 24), ["Helipad", Vector3(-1.5, 1.2, 0)], ["Helipad", Vector3(1.5, 1.2, 0)]], # (11, 12: no Bomb; rows keep the numbers)
	[Vector3(-6, 1, -33), Vector3(6, 1, 33), ["Covered Bridge", Vector3(0, 0.35, -1.5)], ["Covered Bridge", Vector3(0, 0.35, 1.5)]],
]

var fight: Firefight
var round_no := 0 # synced, from 1
var attack := PH.RED # synced: the side with the bomb
var state := CARRIED: # synced
	set(v):
		if v != state:
			state = v
			_beep_t = 0.0
var carrier := 0 # synced: who has it
var lies := Vector3.ZERO # synced: where it is when nobody has it
var busy := 0 # synced: who works on it
var share := 0.0 # synced: how far they are
var pause := false # synced: the round is decided

# server
var _fuse := 0.0
var _wait := 0.0
var _planter := 0
var _last_carrier := 0
var _seen_at := Vector3.ZERO # where its carrier was a moment ago (they may leave the game with it)
var _alone := [false, false, false]
var _ended := false
# here
var _model: Node3D
var _lamp: OmniLight3D
var _zones: Node3D
var _zones_for := -1
var _here_fuse := 0.0
var _kept := {} # buying (BuyMenu): peer -> what they carried out of the last round alive [gun_a, gun_b, armor, gear, grenades]
var _losses := [0, 0, 0] # rounds each side has lost in a row
var _was_planted := false
var shop_at := Vector3.INF # every screen: where this player may buy this round (BuyMenu.BUY_REACH round it)
var _beep_t := 0.0
var _key_t := 0.0
var _shop := {} # server: peer -> where they started this round
var _rng := RandomNumberGenerator.new()


func defend() -> int:
	return PH.BLUE if attack == PH.RED else PH.RED


func spot(i: int) -> Vector3:
	return (PLACES[clampi(fight.game.map_id, 0, PLACES.size() - 1)][2 + i] as Array)[1]


func title(i: int) -> String:
	return str((PLACES[clampi(fight.game.map_id, 0, PLACES.size() - 1)][2 + i] as Array)[0])


## Which marked place `at` (feet) is in: 0 = A, 1 = B, -1 = none.
func zone_at(at: Vector3) -> int:
	for i in 2:
		var s := spot(i)
		if Vector2(s.x - at.x, s.z - at.z).length() < ZONE and absf(at.y - s.y) < 1.3:
			return i
	return -1


# ------------------------------------------------------------------ server

func begin() -> void:
	round_no = 0
	attack = PH.RED if randi() % 2 == 0 else PH.BLUE
	_ended = false
	_fresh_money()
	_next_round()


func buying() -> bool:
	return BuyMenu.on(fight.game)


## The first round, and when the sides change: everybody starts again with the match's money and a pistol.
## `decider` = the last round at five all: everybody has enough for a full buy instead (1.32.0).
func _fresh_money(decider := false) -> void:
	_kept.clear()
	_losses = [0, 0, 0]
	for p in fight.game.all_players():
		p.cash = int(fight.game.rule("money")) if buying() else 0
		if decider and buying():
			p.cash = maxi(p.cash, BuyMenu.DECIDER)
		p.armor = 0
		p.gear = 0


## Server (Firefight._kit): a new round's guns when they are bought: what they lived through the last one with, or a pistol.
func kit(p: Node) -> void:
	var k: Array = _kept.get(p.peer_id, [])
	if k.is_empty():
		fight.give(p, -1, Arsenal.PISTOL)
		p.armor = 0
		p.gear = 0
		p.grenades_left = int(fight.game.rule("grenades"))
	else:
		fight.give(p, int(k[0]), int(k[1]))
		p.armor = int(k[2])
		p.gear = int(k[3]) & ~BuyMenu.KIT if p.side != defend() else int(k[3])
		p.grenades_left = maxi(int(k[4]), int(fight.game.rule("grenades")))


## May this player buy now? (the server asks; every screen asks the same for the menu)
func may_buy(p: Node) -> bool:
	var game: Node = fight.game
	if not buying() or not p.alive or pause or p.team != PH.Team.HUNTER:
		return false
	if game.phase == PH.Phase.HUNTING and float(game.rule("time")) - game.time_left > BuyMenu.BUY_TIME:
		return false
	if game.phase != PH.Phase.HIDING and game.phase != PH.Phase.HUNTING:
		return false
	var at: Vector3 = _shop.get(p.peer_id, Vector3.INF) if multiplayer.is_server() else shop_at
	return at != Vector3.INF and p.global_position.distance_to(at) < BuyMenu.BUY_REACH


## Seconds of buying left (0 = over).
func buy_left() -> float:
	var game: Node = fight.game
	if game.phase == PH.Phase.HIDING:
		return BuyMenu.BUY_TIME + game.time_left
	return maxf(BuyMenu.BUY_TIME - (float(game.rule("time")) - game.time_left), 0.0) if game.phase == PH.Phase.HUNTING else 0.0


func stop() -> void:
	state = CARRIED
	carrier = 0
	busy = 0
	share = 0.0
	pause = false


func ticking() -> bool:
	return state == PLANTED or pause


func _next_round() -> void:
	var game: Node = fight.game
	var last: bool = round_no > 0 and fight.red == fight.blue and fight.red == fight.goal - 1
	var over: bool = round_no > 0 and (last or round_no % int(game.rule("swap")) == 0)
	if buying() and round_no > 0: # who is still standing keeps what they carry
		_kept.clear()
		for p in game.all_players():
			if p.alive and p.team == PH.Team.HUNTER:
				_kept[p.peer_id] = [p.gun_a, p.gun_b, p.armor, p.gear, p.grenades_left]
	if over:
		_fresh_money(last)
		attack = defend()
		if last: # five all: a coin decides who attacks in the last one, and everybody can buy what they like
			attack = PH.RED if randi() % 2 == 0 else PH.BLUE
			print("[PH] bomb: the deciding round, everybody has $%d" % BuyMenu.DECIDER)
		fight._call.rpc("vo_switch", "The sides change over!" if not last else "Last round! Buy what you like")
	round_no += 1
	state = CARRIED
	busy = 0
	share = 0.0
	pause = false
	_alone = [false, false, false]
	var n := [0, 0, 0]
	var players: Array = []
	for p in game.all_players():
		if p.team == PH.Team.HUNTER:
			n[p.side] += 1
			players.append(p)
	for p in game.all_players(): # somebody who came during the last round
		if p.team == PH.Team.NONE and not p.away:
			fight._equip(p, randi() % PropLibrary.HUNTER_MODELS.size())
			p.cash = int(game.rule("money")) if buying() else 0
			p.side = PH.RED if n[PH.RED] < n[PH.BLUE] or (n[PH.RED] == n[PH.BLUE] and fight.red <= fight.blue) else PH.BLUE
			n[p.side] += 1
			players.append(p)
	var space: PhysicsDirectSpaceState3D = game.get_world_3d().direct_space_state
	var places: Array = PLACES[clampi(game.map_id, 0, PLACES.size() - 1)]
	for s: int in [PH.RED, PH.BLUE]:
		var mine := players.filter(func(p: Node) -> bool: return p.side == s)
		var spots := MapBuilder.spawn_spots(space, places[0 if s == attack else 1], maxi(mine.size(), 1), true)
		mine.shuffle()
		for i in mine.size():
			fight.place(mine[i], spots[i], MapBuilder.open_yaw(space, spots[i]), true)
			_shop[mine[i].peer_id] = spots[i]
			if buying():
				_shop_here.rpc_id(mine[i].peer_id, spots[i])
				if BotLauncher.is_bot_name(mine[i].display_name):
					BuyMenu.bot_shop(fight, mine[i], _rng)
		if s == attack:
			_seen_at = spots[0]
		if s == attack and not mine.is_empty():
			var may := mine.filter(func(p: Node) -> bool: return p.peer_id != _last_carrier and not BotLauncher.is_bot_name(p.display_name))
			carrier = (may if not may.is_empty() else mine)[0].peer_id
			_last_carrier = carrier
	_was_planted = false
	game._set_phase(PH.Phase.HIDING, fight.ready_time() + (BuyMenu.FREEZE_MORE if buying() else 0.0))
	print("[PH] bomb: round %d, %s attacks, %s has the bomb" % [round_no, PH.SIDE_NAMES[attack], _name(carrier)])
	_roles.rpc(0.5 if not over else 1.9) # (after "switch sides" when that was said)


func _name(id: int) -> String:
	var p: Node = fight.game.get_player(id)
	return str(p.display_name) if p != null else "nobody"


func _living(side: int) -> Array:
	return fight.game.all_players().filter(func(p: Node) -> bool: return p.alive and p.team == PH.Team.HUNTER and p.side == side)


func tick(delta: float) -> void:
	var game: Node = fight.game
	if pause:
		_wait -= delta
		if _wait <= 0.0:
			if maxi(fight.red, fight.blue) >= fight.goal:
				fight.finish(PH.RED if fight.red > fight.blue else PH.BLUE, 0)
			else:
				_next_round()
		return
	var who: Node = game.get_player(carrier)
	if state == CARRIED and (who == null or not who.alive or who.side != attack):
		drop(who)
	elif state == CARRIED:
		_seen_at = who.global_position
	elif state == DROPPED:
		for p in _living(attack):
			if p.global_position.distance_to(lies) < PICK_UP and not (p.peer_id == _tossed_by and Time.get_ticks_msec() < _tossed_ms):
				carrier = p.peer_id
				state = CARRIED
				print("[PH] bomb: %s picks it up" % p.display_name)
				_said.rpc_id(p.peer_id, "You have the bomb")
				break
	_work(delta)
	if state == PLANTED:
		_fuse -= delta
		if _fuse <= 0.0:
			_explode()
			return
	var a := _living(attack)
	var d := _living(defend())
	for side: int in [PH.RED, PH.BLUE]:
		var l := a if side == attack else d
		if l.size() == 1 and not _alone[side] and fight.game.all_players().filter(func(p: Node) -> bool: return p.side == side).size() > 1:
			_alone[side] = true
			_lonely.rpc_id(l[0].peer_id)
	if d.is_empty():
		_won(attack, "Nobody is left to stop them")
	elif a.is_empty() and state != PLANTED:
		_won(defend(), "The attackers are down")
	elif game.time_left <= 0.0 and state != PLANTED:
		_won(defend(), "Time is up")


## Planting and defusing: the key held down, standing still.
func _work(delta: float) -> void:
	var game: Node = fight.game
	var p: Node = game.get_player(busy)
	if p == null or not _may_work(p) or not fight.holds(p):
		p = null
		for q in _living(attack if state == CARRIED else defend()):
			if fight.holds(q) and _may_work(q):
				p = q
				break
	if p == null:
		busy = 0
		share = 0.0
		return
	if busy != p.peer_id:
		busy = p.peer_id
		share = 0.0
		fight.cancel_reload(p)
	var takes := float(game.rule("plant" if state == CARRIED else "defuse")) * (BuyMenu.KIT_CUT if state != CARRIED and p.gear & BuyMenu.KIT else 1.0)
	share = minf(share + delta / takes, 1.0)
	if share < 1.0:
		return
	busy = 0
	share = 0.0
	if state == CARRIED:
		lies = _floor(p.global_position - p.model.global_basis.z * 0.55, p.global_position)
		state = PLANTED
		carrier = 0
		_fuse = float(game.rule("fuse"))
		_planter = p.peer_id
		p.score += 150
		_was_planted = true
		fight.work[p.peer_id] = int(fight.work.get(p.peer_id, 0)) + Progress.XP_PLANT
		if buying():
			BuyMenu.pay(p, BuyMenu.PLANT)
		fight._medal.rpc_id(p.peer_id, "Planted" + ("\n+$%d" % BuyMenu.PLANT if buying() else ""), 150)
		print("[PH] bomb: %s plants it in the %s" % [p.display_name, title(maxi(zone_at(p.global_position), 0))])
		_planted.rpc(p.peer_id)
	else:
		state = SAFE
		p.score += 250
		fight.work[p.peer_id] = int(fight.work.get(p.peer_id, 0)) + Progress.XP_DEFUSE
		if buying():
			BuyMenu.pay(p, BuyMenu.DEFUSE)
		fight._medal.rpc_id(p.peer_id, "Defused" + ("\n+$%d" % BuyMenu.DEFUSE if buying() else ""), 250)
		print("[PH] bomb: %s makes it safe with %.1f s left" % [p.display_name, _fuse])
		fight.game.play.note_defuse(p, lies, _fuse)
		_cut.rpc()
		_won(defend(), "%s defused the bomb" % p.display_name)


func _may_work(p: Node) -> bool:
	if not p.alive or pause or not _stands(p):
		return false
	if state == CARRIED:
		return p.peer_id == carrier and zone_at(p.global_position) >= 0
	return state == PLANTED and p.side == defend() and p.global_position.distance_to(lies) < REACH


func _stands(p: Node) -> bool:
	var feet: Vector3 = p.global_position
	return not fight.game.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(feet + Vector3.UP * 0.4, feet + Vector3.DOWN * 0.35, PH.LAYER_WORLD)).is_empty()


## Where it comes to lie: on the floor under `at`, or where they stand if that is inside something.
func _floor(at: Vector3, feet: Vector3) -> Vector3:
	var space: PhysicsDirectSpaceState3D = fight.game.get_world_3d().direct_space_state
	if not space.intersect_ray(PhysicsRayQueryParameters3D.create(feet + Vector3.UP * 0.5, at + Vector3.UP * 0.5, PH.LAYER_WORLD)).is_empty():
		at = feet
	var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP * 0.8, at + Vector3.DOWN * 6.0, PH.LAYER_WORLD))
	return hit["position"] if not hit.is_empty() else feet


func drop(p: Node) -> void:
	if state != CARRIED:
		return
	if p != null:
		_seen_at = p.global_position
	lies = _floor(_seen_at, _seen_at)
	state = DROPPED
	carrier = 0
	busy = 0
	share = 0.0
	print("[PH] bomb: it lies on the floor")
	_dropped.rpc()


## Server (1.32.0): the carrier throws the bomb a couple of metres ahead, for a friend to take (not back at once themselves).
func toss(p: Node) -> void:
	if state != CARRIED or p == null or p.peer_id != carrier or not p.alive or pause:
		return
	var ahead: Vector3 = -p.camera.global_basis.z
	ahead = Vector3(ahead.x, 0, ahead.z).normalized() * 2.2
	var hit: Dictionary = p.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p.global_position + Vector3.UP, p.global_position + Vector3.UP + ahead, PH.LAYER_WORLD))
	var to: Vector3 = p.global_position + (ahead if hit.is_empty() else (hit["position"] as Vector3 - p.global_position - Vector3.UP) * 0.7)
	_tossed_by = p.peer_id
	_tossed_ms = Time.get_ticks_msec() + 2500
	_seen_at = to
	print("[PH] bomb: %s drops it" % p.display_name)
	state = CARRIED # (drop() takes it from the carried state)
	carrier = p.peer_id
	lies = _floor(to, p.global_position)
	state = DROPPED
	carrier = 0
	busy = 0
	share = 0.0
	_dropped.rpc()


var _tossed_by := 0
var _tossed_ms := 0


## Somebody went down.
func lost(p: Node) -> void:
	if p.peer_id == carrier:
		drop(p)


func _explode() -> void:
	state = GONE
	_blew.rpc(lies)
	print("[PH] bomb: it goes off")
	for q in fight.game.all_players():
		if not q.alive or q.team != PH.Team.HUNTER:
			continue
		var to: Vector3 = q.global_position + Vector3.UP - lies
		var reaches: bool = fight.game._blast_reaches(lies + Vector3.UP * 0.4, [q.global_position + Vector3.UP * 1.2, q.global_position + Vector3.UP * 0.5], null)
		if to.length() < (BLAST if reaches else BLAST * 0.45):
			fight.hurt(q, null, roundi(lerpf(400.0, 40.0, to.length() / BLAST)), {"gun": Firefight.BY_BOMB, "dir": to.normalized(), "power": 1.0, "how": "blast"})
	var q: Node = fight.game.get_player(_planter)
	if q != null:
		q.score += 100
	_won(attack, "The bomb went off")


func _won(side: int, why: String) -> void:
	if pause:
		return
	pause = true
	_wait = PAUSE
	busy = 0
	share = 0.0
	if side == PH.RED:
		fight.red += 1
	else:
		fight.blue += 1
	for q in fight.game.all_players():
		if q.team == PH.Team.HUNTER and q.side > 0:
			fight.work[q.peer_id] = int(fight.work.get(q.peer_id, 0)) + Progress.XP_BOMB_ROUND
	print("[PH] bomb: %s wins round %d (%s), %d to %d" % [PH.SIDE_NAMES[side], round_no, why, fight.red, fight.blue])
	var ours: Array = fight.game.all_players().filter(func(q: Node) -> bool: return q.team == PH.Team.HUNTER and q.side == side and q.alive)
	if ours.size() == 1: # (1.32.0) the last one standing took the round: a clutch, worth a film
		fight.game.play.note_clutch(ours[0], fight.game.all_players().filter(func(q: Node) -> bool: return q.team == PH.Team.HUNTER and q.side > 0 and q.side != side).size())
	if buying(): # the round's pay: the winners well, the losers more the more they have lost in a row
		var lose := PH.BLUE if side == PH.RED else PH.RED
		_losses[side] = 0
		_losses[lose] += 1
		var by_bomb := state == GONE or state == SAFE
		for p in fight.game.all_players():
			if p.team != PH.Team.HUNTER or p.side <= 0:
				continue
			var money := (BuyMenu.WIN_BOMB if by_bomb else BuyMenu.WIN) if p.side == side else \
				BuyMenu.LOSS + BuyMenu.LOSS_MORE * mini(int(_losses[lose]) - 1, BuyMenu.LOSS_RUN) + (BuyMenu.PLANT_TEAM if _was_planted and p.side == attack else 0)
			BuyMenu.pay(p, money)
			_paid.rpc_id(p.peer_id, money, p.side == side)
	_round_won.rpc(side, why)


# ------------------------------------------------------------------ every screen

## Owner: buy this (BuyHud).
func ask_buy(id: String) -> void:
	_want_buy.rpc_id(1, id)


@rpc("any_peer", "call_local", "reliable")
func _want_buy(id: String) -> void:
	if not multiplayer.is_server():
		return
	var p: Node = fight.game.get_player(multiplayer.get_remote_sender_id())
	if p == null:
		return
	var ok := may_buy(p) and BuyMenu.buy(fight, p, id)
	_bought.rpc_id(p.peer_id, id, ok)


@rpc("authority", "call_local", "reliable")
func _bought(id: String, ok: bool) -> void:
	var game: Node = fight.game
	if game.hud != null and game.hud.buy != null:
		game.hud.buy.answer(id, ok)


@rpc("authority", "call_local", "reliable")
func _shop_here(at: Vector3) -> void:
	shop_at = at


@rpc("authority", "call_local", "reliable")
func _paid(money: int, won: bool) -> void:
	var game: Node = fight.game
	if game.hud != null and game.hud.buy != null:
		game.hud.buy.paid(money, won)


## The start of a round: what my side has to do (1.32.0; it used to play "Attackers win the round" here).
@rpc("authority", "call_local", "reliable")
func _roles(after: float) -> void:
	var me: Node = fight.game.local_player()
	if me != null and me.side > 0:
		Sfx.play_voice(fight.game, "vo_bomb_attack" if me.side == attack else "vo_bomb_defend", after)


@rpc("authority", "call_local", "reliable")
func _said(line: String) -> void:
	if fight.game.hud:
		fight.game.hud.fight.banner(line, Color.WHITE)
	Sfx.play_ui(fight.game, "objective", -8.0)


@rpc("authority", "call_local", "reliable")
func _lonely() -> void:
	Sfx.play_voice(fight.game, "vo_alone", 0.5)
	if fight.game.hud:
		fight.game.hud.fight.banner("You are the last one", Color.WHITE)


@rpc("authority", "call_local", "reliable")
func _dropped() -> void:
	var me: Node = fight.game.local_player()
	if me != null and me.side == attack and fight.game.hud:
		fight.game.hud.fight.banner("The bomb is on the floor!", Color.WHITE)
		Sfx.play_ui(fight.game, "objective_moved", -8.0)


@rpc("authority", "call_local", "reliable")
func _planted(_id: int) -> void:
	_here_fuse = float(fight.game.rule("fuse"))
	_beep_t = 0.3
	fight._call("vo_planted", "The bomb is planted!", PH.SIDE_COLORS[attack])


@rpc("authority", "call_local", "reliable")
func _cut() -> void:
	Sfx.play_at(fight.game, "defuse", lies, 2.0, 14.0, false)


@rpc("authority", "call_local", "reliable")
func _blew(at: Vector3) -> void:
	var game: Node = fight.game
	Sfx.play_at(game, "blast", at + Vector3.UP, 6.0, 60.0, false)
	if DisplayServer.get_name() == "headless":
		return
	Fx.explosion(game, at + Vector3.UP * 0.4)
	for i in 5: # more of them, one after the other: this is no hand grenade
		var a := TAU * i / 5.0 + randf()
		get_tree().create_timer(0.05 + i * 0.07).timeout.connect(func() -> void:
			Fx.explosion(game, at + Vector3(cos(a) * 2.4, 0.5 + randf() * 1.4, sin(a) * 2.4)))
	var me: Node = game.local_player()
	if me != null and me.camera != null:
		me.add_camera_shake(PH.GRENADE_SHAKE_DEG * 2.2 * clampf(1.0 - me.camera.global_position.distance_to(at) / 45.0, 0.15, 1.0), 1.2)


@rpc("authority", "call_local", "reliable")
func _round_won(side: int, why: String) -> void:
	var game: Node = fight.game
	var me: Node = game.local_player()
	if game.hud == null or me == null:
		return
	var ours: bool = me.side == side
	game.hud.fight.round_won("You win the round" if ours else "%s wins the round" % PH.SIDE_NAMES[side], why, PH.SIDE_COLORS[side])
	Sfx.play_ui(game, "objective" if ours else "objective_moved", -3.0)
	if state == GONE:
		Sfx.play_voice(game, "vo_boom", 1.4)
	elif state == SAFE:
		Sfx.play_voice(game, "vo_defused", 0.8)


func _process(delta: float) -> void:
	if fight == null or fight.game == null or DisplayServer.get_name() == "headless":
		return
	var game: Node = fight.game
	var on: bool = fight.mode == PH.Mode.BOMB and (game.phase == PH.Phase.HIDING or game.phase == PH.Phase.HUNTING)
	if not on:
		if _zones != null:
			_zones.queue_free()
			_zones = null
			_zones_for = -1
		if _model != null:
			_model.queue_free()
			_model = null
		return
	if _zones_for != game.map_id:
		_paint_zones()
	_show_bomb(delta)
	if busy != 0 and state == CARRIED: # the keypad
		_key_t -= delta
		if _key_t <= 0.0:
			_key_t = randf_range(0.28, 0.5)
			var p: Node = game.get_player(busy)
			if p != null:
				Sfx.play_at(game, "keypad", p.global_position + Vector3.UP * 0.8, -2.0)
	elif busy != 0 and state == PLANTED: # wire being cut: only who is near hears it (no sign through walls)
		_key_t -= delta
		if _key_t <= 0.0:
			_key_t = randf_range(0.55, 0.95)
			Sfx.play_at(game, "defusing", lies + Vector3.UP * 0.3, -3.0, 3.2, true)


func _show_bomb(delta: float) -> void:
	var game: Node = fight.game
	if _model == null:
		_model = (load("res://assets/fps/bomb.glb") as PackedScene).instantiate() as Node3D
		add_child(_model)
		_lamp = OmniLight3D.new()
		_lamp.light_color = Color(1.0, 0.12, 0.06)
		_lamp.omni_range = 3.2
		_lamp.light_energy = 0.0
		_lamp.position = Vector3(0, 0.55, 0)
		_model.add_child(_lamp)
	var who: Node = game.get_player(carrier)
	_model.visible = state != GONE and not (state == CARRIED and (who == null or not who.alive or who == game.local_player() or who.model == null))
	if not _model.visible:
		return
	if state == CARRIED: # on their back
		var back: Transform3D = who.model.global_transform
		_model.global_transform = Transform3D(back.basis.orthonormalized() * Basis.from_euler(Vector3(-PI * 0.5, 0, PI)) * 0.78, back * Vector3(0, 1.13 if not who.crouching else 0.78, 0.17 if not who.crouching else 0.34))
	else:
		_model.global_transform = Transform3D(Basis(Vector3.UP, 0.6), lies)
	_lamp.light_energy = move_toward(_lamp.light_energy, 0.0, delta * 16.0)
	if state != PLANTED:
		return
	_here_fuse = maxf(_here_fuse - delta, 0.0)
	_beep_t -= delta
	if _beep_t <= 0.0:
		var left := _here_fuse / float(fight.game.rule("fuse"))
		_beep_t = lerpf(0.16, 1.05, pow(left, 0.75))
		_lamp.light_energy = 3.2
		Sfx.play_at(game, "bomb_beep", lies + Vector3.UP * 0.3, 1.0, 9.0, false)


## A ring and a letter on the floor, sprayed on.
func _paint_zones() -> void:
	_zones_for = fight.game.map_id
	if _zones != null:
		_zones.queue_free()
	_zones = Node3D.new()
	add_child(_zones)
	for i in 2:
		var d := Decal.new()
		d.size = Vector3(ZONE * 2.0, 0.36, ZONE * 2.0) # (1.32.0: 1.2 m high, it painted the letters up the sides of furniture)
		d.texture_albedo = load("res://assets/art/site_%s.png" % ["a", "b"][i])
		d.texture_emission = d.texture_albedo
		d.emission_energy = 0.35
		d.albedo_mix = 0.95
		d.upper_fade = 0.1
		d.lower_fade = 0.1
		d.cull_mask = MapLight.DECALS_ON
		_zones.add_child(d)
		d.global_position = spot(i) + Vector3.UP * 0.06


# ------------------------------------------------------------------ HUD

func prompt(me: Node) -> Array:
	if pause or fight.game.phase != PH.Phase.HUNTING or not me.alive:
		return []
	var k := Net.key_text("use")
	if state == CARRIED and me.peer_id == carrier and zone_at(me.global_position) >= 0:
		return [k, "Hold to plant the bomb" if busy != me.peer_id else "Planting", share if busy == me.peer_id else 0.0, true]
	if state == PLANTED and me.side == defend() and me.global_position.distance_to(lies) < REACH:
		if busy != 0 and busy != me.peer_id:
			return ["", "%s is defusing it" % _name(busy), share, true]
		return [k, "Hold to defuse" if busy != me.peer_id else "Defusing", share if busy == me.peer_id else 0.0, true]
	return []


func clock(_me: Node) -> Array:
	if pause:
		return ["- -", false]
	if state == PLANTED:
		return ["Bomb", fmod(Time.get_ticks_msec() * 0.001, 1.0) < 0.6]
	return []


func line(me: Node) -> String:
	return "Round %d  ·  %s  ·  first to %d" % [round_no, "you attack" if me.side == attack else "you defend", fight.goal]


func start_line(me: Node) -> Array:
	var c: Color = PH.SIDE_COLORS[me.side].lightened(0.35) if me.side > 0 else UiTheme.PAPER
	if me.side != attack:
		return ["You defend. Keep them away from A and B", c]
	if me.peer_id == carrier:
		return ["You have the bomb. Plant it at A or B", c]
	return ["You attack. Get the bomb to A or B", c]


func signs(me: Node) -> Array:
	var out := []
	if state == CARRIED or state == DROPPED:
		for i in 2:
			out.append({"at": spot(i) + Vector3.UP * 1.5, "text": title(i), "color": Color(0.72, 0.5, 0.06) if me.side == attack else Color(0.2, 0.42, 0.5), "letter": ["A", "B"][i],
				"sub": "plant here" if me.peer_id == carrier else ("defend" if me.side != attack else "")})
	if state == DROPPED and me.side == attack:
		out.append({"at": lies + Vector3.UP * 0.6, "text": "The bomb", "color": UiTheme.RED, "letter": "!", "busy": true, "sub": "pick it up"})
	elif state == CARRIED and me.side == attack and me.peer_id != carrier:
		var p: Node = fight.game.get_player(carrier)
		if p != null and p.alive:
			out.append({"at": p.global_position + Vector3.UP * 2.75, "text": "Has the bomb", "color": UiTheme.RED.darkened(0.1), "letter": "!", "sub": ""})
	elif state == PLANTED: # (1.32.0) only the defenders see that it is being defused: the attackers have to listen for it
		var ours: bool = me.side == defend()
		out.append({"at": lies + Vector3.UP * 0.6, "text": "The bomb", "color": UiTheme.RED, "letter": "!", "busy": true, "share": share if ours else 0.0,
			"sub": ("being defused" if busy != 0 and ours else ("guard it" if me.side == attack else "defuse it"))})
	return out


# ------------------------------------------------------------------ bots

## The place this round's attackers go for (the same for all of them, also in separate programs).
func plan() -> int:
	return absi(hash([round_no, attack, fight.red * 7 + fight.blue, fight.game.map_id])) % 2


## What a bot does before anything else: true = it is busy with that.
func bot(b: FightBrain, delta: float) -> bool:
	var p: Node = b.p
	b.use = false
	if pause:
		return false
	var key := state * 1000 + round_no
	if key != b.job:
		b.job = key
		b.halt()
	var calm: bool = b._foe == null and Time.get_ticks_msec() - b.hurt_ms > 1200
	if state == CARRIED and p.peer_id == carrier and zone_at(p.global_position) >= 0 and (calm or busy == p.peer_id and b._foe == null):
		b.use = true
		b.look_down(spot(zone_at(p.global_position)), delta)
		return true
	if state == PLANTED and p.side == defend() and p.global_position.distance_to(lies) < REACH * 0.85 and (calm or _here_fuse < 9.0 and b._foe == null):
		b.use = true
		b.look_down(lies, delta)
		return true
	return false


## Where a bot goes next (INF = wherever the enemy is).
func bot_goal(p: Node, rng: RandomNumberGenerator) -> Vector3:
	if pause:
		return Vector3.INF
	if state == PLANTED:
		if p.side == defend():
			var near: Node = null
			for q in _living(defend()):
				if near == null or q.global_position.distance_to(lies) < near.global_position.distance_to(lies):
					near = q
			return lies if near == p or rng.randf() < 0.5 else _around(lies, rng, 7.0)
		return _around(lies, rng, 10.0)
	if p.side == attack:
		if state == DROPPED:
			return lies
		if p.peer_id == carrier:
			return spot(plan())
		return _around(spot(plan()), rng, 8.0)
	if state == DROPPED and rng.randf() < 0.6:
		return _around(lies, rng, 9.0)
	return _around(spot(p.peer_id % 2 if rng.randf() < 0.75 else rng.randi() % 2), rng, 8.0)


func _around(at: Vector3, rng: RandomNumberGenerator, far: float) -> Vector3:
	var near := []
	for s in NavBook.spots(fight.game.map_id):
		if s.distance_to(at) < far + 1.0 and absf(s.y - 1.0 - at.y) < 1.5:
			near.append(s - Vector3.UP)
	return near[rng.randi() % near.size()] if not near.is_empty() else at
