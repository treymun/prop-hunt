class_name Arsenal
extends RefCounted
## The guns of the shooter modes (1.30.0): what each one does. Prop hunt has its own numbers in PH and never reads these.
## The server decides with them, the owner's recoil and spread and the bots use them too. A gun is known by its number
## everywhere (player.weapon, ViewGun, HunterBody, Weapons.make): only append.

const AK := 0
const SHOTGUN := 1
const SNIPER := 2
const PISTOL := 3
const SMG := 4
const CARBINE := 5 # (from here on 1.31.0)
const MARKSMAN := 6
const LMG := 7
const MAGNUM := 8
const AUTOSHOT := 9
const RAYGUN := 10
const BULLPUP := 11 # (from here on 1.31.0: more guns for the custom classes)
const BATTLE := 12
const PDW := 13
const DOUBLE := 14
const MPISTOL := 15
const CANNON := 16
const COIL := 17 # (from here on 1.33.0: the wonder weapons, one for each Zombies map, nowhere else)
const CRYO := 18
const TIDE := 19
const COUNT := 20
## What the number keys pick (1.31.0: a key's guns in turn when pressed again), and every gun the crate may hold.
static var SLOTS: Array = GunBook.slots()
static var PRIMARY: Array = GunBook.listed("primary")
static var SIDEARMS: Array = GunBook.listed("sidearm") # carried in the other hand; the one gun for a player who is down
static var BY_RULE: Array = GunBook.rules() # the match rule "guns" (MatchRules.GUNS): -1 everybody chooses, -2 a surprise, -3 classes (Loadouts), -4 the buy menu (BuyMenu)
static var PROP_HUNT: Array = GunBook.listed("prop_hunt") # all that prop hunt ever shows

## What each gun does: STATS of its file in scripts/guns/ (the notes on every entry: scripts/gun_book.gd). These tables are
## built from those files (GunBook); change a gun there.
static var GUNS: Array = GunBook.column("STATS")
## What a reload sounds like: [s on the AK's clock (PH.AK_RELOAD_TIME), sound, dB, true = only after the last round].
static var FOLEY: Array = GunBook.column("FOLEY")
static var LINES: Array = GunBook.column("LINE")


static func of(gun: int) -> Dictionary:
	return GUNS[clampi(gun, 0, COUNT - 1)]


static func scoped(gun: int) -> bool:
	return bool(of(gun).get("scope", false))


static func by_shell(gun: int) -> bool:
	return bool(of(gun).get("shells", false))


## Shot out of it in one go: a shotgun's.
static func pellets(gun: int) -> int:
	return int(of(gun)["pellets"])


## "pump", "bolt" or "": worked by hand after every shot.
static func act(gun: int) -> String:
	return str(of(gun).get("act", ""))


## Broken open to load (the double barrel): both shells at once.
static func breaks(gun: int) -> bool:
	return bool(of(gun).get("break", false))


## Carried in the other hand (Loadouts, a player who is down).
static func sidearm(gun: int) -> bool:
	return SIDEARMS.has(gun)


## Worth looking down the sights of (a shotgun is only brought up to the shoulder).
static func sighted(gun: int) -> bool:
	return pellets(gun) == 1


## Any of them, the ray gun now and then.
static func any(but: Array = []) -> int:
	var may := []
	for g: int in PRIMARY:
		if not but.has(g):
			for i in 1 if g == RAYGUN else 3:
				may.append(g)
	return may[randi() % may.size()]


## The gun whose sounds are called that (test hooks), -1 = none.
static func called(what: String) -> int:
	for g in COUNT:
		if str(of(g)["sound"]) == what:
			return g
	return -1


## (1.33.0) The light a ray gun or wonder weapon shoots, and the forged one's own (Firefight and the first-person gun ask here).
const RAY_BETTER := Color(1.0, 0.25, 0.20) # the ray gun after the workbench
const WONDER_BETTER := {COIL: Color(0.78, 0.35, 1.0), CRYO: Color(0.85, 0.7, 1.0), TIDE: Color(0.15, 0.45, 1.0)}
static var _tracer: Array = []


static func ray_color(gun: int, better: bool) -> Color:
	if not better:
		if _tracer.is_empty():
			_tracer = GunBook.part("SHOT", "tracer")
		return _tracer[gun]
	return RAY_BETTER if gun == RAYGUN else WONDER_BETTER.get(gun, RAY_BETTER)


## (1.33.0) One of the three wonder weapons (Zombies only: in no list of the other modes, only in the crate of its own map).
static func wonder(gun: int) -> bool:
	return gun >= COIL and gun <= TIDE


## Shoots light, not bullets (no flash, no smoke, no brass, a bolt that is seen to fly): the ray gun and the wonder weapons.
static func is_ray(gun: int) -> bool:
	return gun == RAYGUN or wonder(gun)


static func gun_name(gun: int) -> String:
	return str(of(gun)["name"])


## What each gun (by its number) is called once it has come out of the forge in the zombie mode (1.31.0).
static var FORGED: Array = GunBook.column("FORGED")


static func forged_name(gun: int) -> String:
	return str(FORGED[gun]) if gun >= 0 and gun < FORGED.size() else gun_name(gun)


## What one bullet does to a person `dist` metres away, at `height` metres above their feet (`tall` = how tall they stand).
static func damage(gun: int, dist: float, head: bool, height: float, tall: float, better := false) -> int:
	var g := of(gun)
	var d := lerpf(float(g["dmg"]), float(g["low"]), smoothstep(float(g["near"]), float(g["far"]), dist))
	if head:
		d *= float(g["head"])
	elif height < tall * 0.42:
		d *= float(g["legs"])
	return maxi(roundi(d * (2.0 if better else 1.0)), 1)


static func mag(gun: int, better := false) -> int:
	return ceili(float(of(gun)["mag"]) * (1.5 if better else 1.0))


static func spare(gun: int, better := false) -> int:
	return ceili(float(of(gun)["spare"]) * (1.5 if better else 1.0))
