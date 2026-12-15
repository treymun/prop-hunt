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
const SOAK := 0.45 # of a hit's damage the vest takes...
const WEAR := 0.5 # ...and loses half of that in points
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
const KILL_BY := {Arsenal.SMG: 600, Arsenal.PDW: 600, Arsenal.SHOTGUN: 900, Arsenal.DOUBLE: 900, Arsenal.AUTOSHOT: 900, Arsenal.SNIPER: 100}
const KILL_BASH := 1500

const CATS := ["Pistols", "SMGs & shotguns", "Rifles", "Heavy & long", "Gear"]
## The shelves: [id, name, price, category, gun (Arsenal) or -1, a line]
const ITEMS := [
	["magnum", "Magnum", 700, 0, Arsenal.MAGNUM, "Six heavy rounds. Replaces the pistol"],
	["mpistol", "Machine pistol", 500, 0, Arsenal.MPISTOL, "Full auto in one hand. Replaces the pistol"],
	["cannon", "Hand cannon", 800, 0, Arsenal.CANNON, "Two to drop anyone. Replaces the pistol"],
	["smg", "SMG", 1250, 1, Arsenal.SMG, "Fast and light. Pays double for kills"],
	["pdw", "PDW", 1400, 1, Arsenal.PDW, "Forty rounds, quick feet. Pays double"],
	["shotgun", "Shotgun", 1100, 1, Arsenal.SHOTGUN, "One pump, one body. Kills pay $900"],
	["double", "Double barrel", 1300, 1, Arsenal.DOUBLE, "Two blasts, then reload. Kills pay $900"],
	["ak", "AK-47", 2700, 2, Arsenal.AK, "One headshot does it"],
	["bullpup", "Bullpup rifle", 2850, 2, Arsenal.BULLPUP, "Short and quick, best up close"],
	["carbine", "Carbine", 2900, 2, Arsenal.CARBINE, "Calm, true and quick"],
	["battle", "Battle rifle", 3500, 2, Arsenal.BATTLE, "Three to the chest, heavy kick"],
	["autoshot", "Auto shotgun", 1900, 3, Arsenal.AUTOSHOT, "Shells as fast as you pull"],
	["lmg", "Machine gun", 5000, 3, Arsenal.LMG, "A hundred rounds, slow legs"],
	["marksman", "Marksman rifle", 3300, 3, Arsenal.MARKSMAN, "Two to the chest"],
	["sniper", "Sniper rifle", 4750, 3, Arsenal.SNIPER, "One shot. Kills pay $100"],
	["vest", "Kevlar vest", 650, 4, -1, "Takes almost half of every body hit"],
	["helmet", "Vest + helmet", 1000, 4, -1, "And the head is covered too"],
	["frag", "Frag grenade", 300, 4, -1, "Two at most"],
	["kit", "Defuse kit", 400, 4, -1, "Defenders: defuse almost twice as fast"],
]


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
		return "Defenders only" if id == "kit" and p.side != defenders else ("Two at most" if id == "frag" else "You have it")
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
		_:
			if Arsenal.sidearm(gun):
				fight.give(p, p.gun_a, gun)
			else:
				fight.give(p, gun, p.gun_b)
	print("[PH] bomb: %s buys the %s for $%d ($%d left)" % [p.display_name, it[1], cost, p.cash])
	return true


static func pay(p: Node, money: int) -> void:
	p.cash = clampi(p.cash + money, 0, MOST)


static func kill_pay(gun: int) -> int:
	if gun == Firefight.BY_BASH:
		return KILL_BASH
	return int(KILL_BY.get(gun, KILL))


## Server: what a bot buys at the start of a round, the way a sensible player would.
static func bot_shop(fight: Firefight, p: Node, rng: RandomNumberGenerator) -> void:
	var rifle: String = ["ak", "carbine", "ak", "marksman", "bullpup", "battle"][rng.randi() % 6]
	if p.cash >= 4750 + 1000 and rng.randf() < 0.18:
		rifle = "sniper"
	var plan: Array = []
	if p.cash >= 3700:
		plan = [rifle, "helmet", "frag", "kit"]
	elif p.cash >= 2400:
		plan = [["smg", "shotgun", "autoshot", "pdw", "double"][rng.randi() % 5], "vest", "frag"]
	elif p.cash >= 1300 and rng.randf() < 0.5:
		plan = ["vest", ["magnum", "mpistol", "cannon"][rng.randi() % 3]]
	for id: String in plan:
		buy(fight, p, id)


## 0..1 bars for the menu: damage, fire rate, reach, legs.
static func bars(gun: int) -> Array:
	var g := Arsenal.of(gun)
	var dmg := float(g["dmg"]) * float(g.get("pellets", 1)) * 0.8
	return [clampf(sqrt(dmg / 80.0), 0.05, 1.0), clampf((1.0 / float(g["cool"])) / 13.0, 0.05, 1.0),
		clampf(float(g["far"]) / 90.0, 0.05, 1.0), clampf((float(g["move"]) - 0.8) / 0.25, 0.05, 1.0)]
