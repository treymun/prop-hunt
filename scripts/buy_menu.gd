class_name BuyMenu
extends RefCounted
## Bomb's money and what it buys (1.31.0, the match rule "guns" = Buy menu, Bomb's standard), the way a tactical shooter does it.
## Everybody starts with the rule "money"; kills, plants, defuses and the end of every round pay; who lives through a round keeps
## what they carry, who fell starts the next with a pistol. Buying is open in the countdown and the first BUY_TIME seconds of a
## round, near where one started. The server decides everything here (BombFight); BuyHud is the menu, on the "buy" key.

const START := 800
const MOST := 16000
const BUY_TIME := 20.0 # s into the round...
const BUY_REACH := 16.0 # ...and m from where one started
const FREEZE_MORE := 5.0 # s more countdown for shopping
const HELMET := 1 # Player.gear bits
const KIT := 2
const SMOKE := 4 # (1.32.0) a smoke grenade, one at most
const FLASH_ONE := 8 # (1.32.0) flashbangs: gear bits 3..4 count them, two at most
const FLASH_MASK := 24
const MOST_FLASHES := 2
## The vest (1.32.0): each gun goes through it by its own share (STATS "pen" of its file: the sniper all of it, a pistol about
## half); what it stops, it loses half of in points, and a worn vest stops less.
const PEN_GRENADE := 0.7
const WEAR := 0.5
const KIT_CUT := 0.55 # a defuse kit: the defuse takes this much of the time
const MOST_FRAGS := 2
const WIN := 3250
const WIN_BOMB := 3500 # won by the bomb going off or being defused
const LOSS := 1400
const LOSS_MORE := 500 # for each round lost in a row before (at most LOSS_RUN)
const LOSS_RUN := 4
const PLANT_TEAM := 800 # the attackers planted, and lost all the same
const PLANT := 300
const DEFUSE := 300
const KILL := 300
static var KILL_BY: Dictionary = GunBook.kill_pays()
const KILL_BASH := 1500
const DECIDER := 5000 # the last round at five all: everybody has at least this (1.32.0)

const CATS := ["Pistols", "SMGs & shotguns", "Rifles", "Heavy & long", "Gear"]
## The shelves: [id, name, price, category, gun (Arsenal) or -1, a line]
## The guns' rows come from scripts/guns/ (BUY); the gear stays here, in the rows no gun takes.
const GEAR := [
	["vest", "Kevlar vest", 650, 4, -1, "Softens body hits; rifles still go through"],
	["helmet", "Vest + helmet", 1000, 4, -1, "And the head is covered too"],
	["frag", "Frag grenade", 300, 4, -1, "Two at most"],
	["kit", "Defuse kit", 400, 4, -1, "Defenders: defuse almost twice as fast"],
	["smoke", "Smoke grenade", 300, 4, -1, "A thick cloud for 16 s: cross a lane unseen"],
	["flash", "Flashbang", 200, 4, -1, "Whites out who looks at it. Two at most"],
]
static var ITEMS: Array = GunBook.buy_items(GEAR)


static func on(game: Node) -> bool:
	return game.fight != null and game.fight.mode == PH.Mode.BOMB and int(game.rule("guns")) == MatchRules.BUY


static func item(id: String) -> Array:
	for it: Array in ITEMS:
		if it[0] == id:
			return it
	return []


## What `id` costs this player now ($350 for the helmet over a whole vest), -1 = they may not or need not buy it.
static func price(p: Node, id: String, defenders: int) -> int:
	var it := item(id)
	if it.is_empty():
		return -1
	match id:
		"vest":
			return -1 if p.armor >= 100 else int(it[2])
		"helmet":
			if p.gear & HELMET and p.armor >= 100:
				return -1
			return 350 if p.armor >= 100 else int(it[2])
		"frag":
			return -1 if p.grenades_left >= MOST_FRAGS else int(it[2])
		"kit":
			return -1 if p.gear & KIT or p.side != defenders else int(it[2])
		"smoke":
			return -1 if p.gear & SMOKE else int(it[2])
		"flash":
			return -1 if flashes(p) >= MOST_FLASHES else int(it[2])
	if int(it[4]) == p.gun_a or int(it[4]) == p.gun_b:
		return -1
	return int(it[2])


## Why `id` can't be bought ("" = it can).
static func why_not(p: Node, id: String, defenders: int) -> String:
	var it := item(id)
	if it.is_empty():
		return "?"
	var cost := price(p, id, defenders)
	if cost < 0:
		return "Defenders only" if id == "kit" and p.side != defenders else ("Two at most" if id == "frag" or id == "flash" else ("One at most" if id == "smoke" else "You have it"))
	if p.cash < cost:
		return "Not enough money"
	return ""


## Server: buy it (BombFight checks the time and place first). True if it was bought.
static func buy(fight: Firefight, p: Node, id: String) -> bool:
	var defenders := fight.bomb.defend()
	if why_not(p, id, defenders) != "":
		return false
	var cost := price(p, id, defenders)
	var it := item(id)
	p.cash -= cost
	var gun := int(it[4])
	match id:
		"vest":
			p.armor = 100
		"helmet":
			p.armor = 100
			p.gear |= HELMET
		"frag":
			p.grenades_left += 1
		"kit":
			p.gear |= KIT
		"smoke":
			p.gear |= SMOKE
		"flash":
			p.gear += FLASH_ONE
		_:
			if Arsenal.sidearm(gun):
				fight.give(p, p.gun_a, gun)
			else:
				fight.give(p, gun, p.gun_b)
	print("[PH] bomb: %s buys the %s for $%d ($%d left)" % [p.display_name, it[1], cost, p.cash])
	return true


static func flashes(p: Node) -> int:
	return (int(p.gear) & FLASH_MASK) >> 3


static func pay(p: Node, money: int) -> void:
	p.cash = clampi(p.cash + money, 0, MOST)


static func kill_pay(gun: int) -> int:
	if gun == Firefight.BY_BASH:
		return KILL_BASH
	return int(KILL_BY.get(gun, KILL))


## Server: what a bot buys at the start of a round, the way a sensible player would: it keeps a gun it lived through the last
## round with (1.32.0: it used to throw a good rifle away for another), and buys something even on the first round.
static func bot_shop(fight: Firefight, p: Node, rng: RandomNumberGenerator) -> void:
	var rifle: String = ["ak", "carbine", "ak", "marksman", "bullpup", "battle"][rng.randi() % 6]
	if p.cash >= 4750 + 1000 and rng.randf() < 0.18:
		rifle = "sniper"
	var had := shelf_of(p.gun_a) # -1 = no gun but the pistol
	var plan: Array = []
	if had >= 2 or (had == 1 and p.cash < 4500): # a rifle (or a cheaper gun on a tight budget): keep it, buy what is around it
		plan = ["helmet", "frag", "kit"] if p.cash >= 1800 else ["vest"]
	elif p.cash >= 3700:
		plan = [rifle, "helmet", "frag", "kit"]
	elif p.cash >= 2400:
		plan = [["smg", "shotgun", "autoshot", "pdw", "double"][rng.randi() % 5], "vest", "frag"]
	elif p.cash >= 1300 and rng.randf() < 0.5:
		plan = ["vest", ["magnum", "mpistol", "cannon"][rng.randi() % 3]]
	elif p.cash >= 650: # the pistol round: a vest or a better pistol
		plan = ["vest"] if rng.randf() < 0.5 else [["cannon", "magnum", "mpistol"][rng.randi() % 3]]
	for id: String in plan:
		buy(fight, p, id)
	if had != shelf_of(p.gun_a) or not plan.is_empty():
		print("[PH] bomb: %s shopped (%s), $%d left" % [p.display_name, Arsenal.of(p.gun_a)["name"] if p.gun_a >= 0 else "pistol", p.cash])


## The shelf a gun is sold on (CATS), -1 = not sold (or none).
static func shelf_of(gun: int) -> int:
	if gun < 0:
		return -1
	for it: Array in ITEMS:
		if int(it[4]) == gun:
			return int(it[3])
	return -1


## Share of a hit that goes through a vest or helmet (1.32.0).
static func pen(gun: int) -> float:
	if gun == -3 or gun == -4: # Firefight.BY_BASH, BY_BOMB (named here, the check tools could not load this file)
		return 1.0
	if gun < 0:
		return PEN_GRENADE
	return float(Arsenal.of(gun).get("pen", 0.6))


## 0..1 bars for the menu: damage, fire rate, reach, legs.
static func bars(gun: int) -> Array:
	var g := Arsenal.of(gun)
	var dmg := float(g["dmg"]) * float(g.get("pellets", 1)) * 0.8
	return [clampf(sqrt(dmg / 80.0), 0.05, 1.0), clampf((1.0 / float(g["cool"])) / 13.0, 0.05, 1.0),
		clampf(float(g["far"]) / 90.0, 0.05, 1.0), clampf((float(g["move"]) - 0.8) / 0.25, 0.05, 1.0)]
