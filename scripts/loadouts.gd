class_name Loadouts
## The classes of Team Deathmatch, Free for All and Hold the Room (1.31.0: the match rule "guns" = Classes, their standard). Each
## class has its own guns and something of its own. Before a life the number keys pick one; the same key again changes its gun
## (Gunner.number -> Firefight.ask_role). The server hands the loadout out in Firefight.place / _kit.

const RULE := 13 # MatchRules.GUNS / Arsenal.BY_RULE: "Classes"
const NAMES := ["Assault", "Rusher", "Heavy", "Recon", "Medic"]
const LINES := ["Steady at every range", "Quick legs, up close", "Tough, a hundred rounds", "Far eyes, quick aim", "Heals fast, heals friends"]
## (1.32.0) the newer guns are in the five classes too, not only in the custom ones
const GUNS := [[Arsenal.AK, Arsenal.CARBINE, Arsenal.BATTLE], [Arsenal.SMG, Arsenal.PDW, Arsenal.BULLPUP, Arsenal.SHOTGUN],
	[Arsenal.LMG, Arsenal.AUTOSHOT, Arsenal.DOUBLE], [Arsenal.SNIPER, Arsenal.MARKSMAN], [Arsenal.CARBINE, Arsenal.BULLPUP, Arsenal.SMG]]
const SIDEARM := [Arsenal.PISTOL, Arsenal.MPISTOL, Arsenal.MAGNUM, Arsenal.CANNON, Arsenal.PISTOL]
const PERKS := [["+1 grenade", "+50% spare ammo"], ["+8% speed", "Machine pistol, aims 15% faster"], ["+25% health", "Magnum, -6% speed"],
	["Aims 30% faster, sprints into aim quicker", "Hand cannon"], ["Heals sooner and twice as fast", "Friends near you heal too"]]
const COLORS := [Color(0.85, 0.27, 0.18), Color(0.95, 0.62, 0.12), Color(0.35, 0.45, 0.6), Color(0.2, 0.62, 0.4), Color(0.86, 0.2, 0.45)]
const SPEED := [1.0, 1.08, 0.94, 1.0, 1.0]
const HEALTH := [1.0, 1.0, 1.25, 1.0, 1.0]
const AIM := [1.0, 0.85, 1.0, 0.7, 1.0] # (how long aiming takes)
const AMMO := [1.5, 1.0, 1.0, 1.0, 1.0] # (spare rounds)
const GRENADES := [1, 0, 0, 0, 0] # (more than the match rule gives)
const MEDIC := 4
# custom classes (1.31.0): three of one's own, on the keys 6 to 8 (Settings.fight_role 5..7), made in the Locker. Each has
# any main gun but the ray gun, a sidearm, and the knack of one of the five classes above.
const CUSTOM := 3
const FIRST_CUSTOM := 5
const KNACKS := ["Bandolier", "Quick feet", "Armour", "Steady aim", "Field medic"] # (the five classes' knacks, by class)
const KNACK_LINES := ["+1 grenade, +50% spare ammo", "+8% speed, aims 15% faster", "+15% health, -6% speed (also sliding)", "Aims 30% faster, sprints into aim quicker", "Heals fast, and friends near you"]
const CUSTOM_ARMOUR := 1.15 # (1.32.0) a custom class's Armour: less than the Heavy's +25%, which comes with its slow guns
const SPRINT_OUT := [1.0, 1.0, 1.0, 0.7, 1.0] # (1.32.0) how long sprint-to-fire takes: Recon's steady aim is quicker there too
static var CUSTOM_GUNS: Array = GunBook.listed("custom")
static var SIDEARMS: Array = GunBook.listed("sidearm")
const CUSTOM_COLOR := Color(0.22, 0.22, 0.26)
const DEFAULTS := [["Custom 1", Arsenal.BULLPUP, Arsenal.MPISTOL, 1], ["Custom 2", Arsenal.BATTLE, Arsenal.CANNON, 0], ["Custom 3", Arsenal.PDW, Arsenal.PISTOL, 4]]
const MEDIC_REACH := 9.0 # m: friends this near a medic heal like one
const HEAL_WAIT := 0.5 # a medic's (and the friends') wait before health comes back...
const HEAL_RATE := 2.0 # ...and how much faster it comes


static func on(game: Node) -> bool:
	return int(game.rule("guns")) == RULE and game.fight != null and game.fight.mode != PH.Mode.ZOMBIES and game.fight.mode != 0


static func valid(role: int) -> bool:
	return role >= 0 and role < NAMES.size()


## A custom class as the server takes it: [name, main gun, sidearm, knack].
static func custom_ok(c: Variant) -> bool:
	return c is Array and (c as Array).size() == 4 and CUSTOM_GUNS.has(int(c[1])) and SIDEARMS.has(int(c[2])) and valid(int(c[3]))


## Settings.fight_role 5..7 is a custom class: which one (-1 = a class of the five).
static func slot(role: int) -> int:
	return role - FIRST_CUSTOM if role >= FIRST_CUSTOM and role < FIRST_CUSTOM + CUSTOM else -1


## The main gun of a class: `which` of its guns (wraps round).
static func gun(role: int, which: int) -> int:
	if not valid(role):
		return Arsenal.AK
	var list: Array = GUNS[role]
	return int(list[posmod(which, list.size())])


static func speed(role: int) -> float:
	return float(SPEED[role]) if valid(role) else 1.0


static func aim(role: int) -> float:
	return float(AIM[role]) if valid(role) else 1.0


static func health(role: int, custom := false) -> float:
	if custom and role == 2:
		return CUSTOM_ARMOUR
	return float(HEALTH[role]) if valid(role) else 1.0
