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
const COUNT := 17
## What the number keys pick (1.31.0: a key's guns in turn when pressed again), and every gun the crate may hold.
const SLOTS := [[AK, BULLPUP], [CARBINE, BATTLE], [SMG, PDW], [LMG], [SHOTGUN, DOUBLE], [AUTOSHOT], [MARKSMAN], [SNIPER], [MAGNUM, CANNON, MPISTOL], [RAYGUN]]
const PRIMARY := [AK, CARBINE, SMG, LMG, SHOTGUN, AUTOSHOT, MARKSMAN, SNIPER, MAGNUM, RAYGUN, BULLPUP, BATTLE, PDW, DOUBLE, CANNON, MPISTOL]
const SIDEARMS := [PISTOL, MAGNUM, MPISTOL, CANNON] # carried in the other hand; the one gun for a player who is down
const BY_RULE := [-1, AK, SMG, SHOTGUN, SNIPER, PISTOL, -2, CARBINE, MARKSMAN, LMG, MAGNUM, AUTOSHOT, RAYGUN, -3, -4, BULLPUP, BATTLE, PDW, DOUBLE, MPISTOL, CANNON] # the match rule "guns" (MatchRules.GUNS): -1 everybody chooses, -2 a surprise, -3 classes (Loadouts), -4 the buy menu (BuyMenu)
const PROP_HUNT := [AK, SHOTGUN, SNIPER] # all that prop hunt ever shows

## dmg: to the body, up close; from `near` to `far` metres it falls to `low`. head: times that for a head. legs: times that below the hips.
## cool: s between shots. auto: keeps firing. mag / spare: rounds in it / carried (a fresh life). reload: s (the shotgun: one shell).
## hip / walk / air: degrees the shots stray (standing, at a run, off the floor), aim: share of it with the gun at the eye.
## bloom: degrees every shot adds, the most of it, back per second. up / side: what a shot does to the view (degrees).
## zoom: the picture's share of the normal view when aiming. ads: s to bring it up. move: how quick one is with it.
## sprint_out: s from a sprint until it shoots.
## Only some have: scope (the picture fills with it), act ("pump" / "bolt": worked by hand after every shot), shells (loaded one by one),
## burst: [metres, damage in the middle, at the edge] of what goes off where it hits, dead: times the damage to what should be dead already.
const GUNS := [
	{"name": "AK-47", "tag": "AK", "sound": "ak", "dmg": 29, "low": 22, "near": 24.0, "far": 48.0, "head": 1.65, "legs": 0.85, "cool": 0.12, "auto": true,
		"mag": 30, "spare": 120, "reload": 1.95, "hip": 1.5, "walk": 1.6, "air": 4.0, "aim": 0.10, "bloom": [0.22, 2.2, 7.0], "up": 0.52, "side": 0.30,
		"zoom": 0.76, "ads": 0.17, "move": 0.95, "sprint_out": 0.19, "pellets": 1, "power": 0.3},
	{"name": "Shotgun", "tag": "SHOTGUN", "sound": "shotgun", "dmg": 15, "low": 3, "near": 6.0, "far": 18.0, "head": 1.25, "legs": 1.0, "cool": 0.82, "auto": false,
		"act": "pump", "shells": true, "mag": 6, "spare": 30, "reload": 0.48, "hip": 3.4, "walk": 0.0, "air": 0.0, "aim": 0.85, "bloom": [0.0, 0.0, 1.0], "up": 2.2, "side": 0.25,
		"zoom": 0.86, "ads": 0.15, "move": 0.97, "sprint_out": 0.20, "pellets": 9, "power": 0.8},
	{"name": "Sniper rifle", "tag": "SNIPER", "sound": "sniper", "dmg": 100, "low": 100, "near": 200.0, "far": 201.0, "head": 2.0, "legs": 0.75, "cool": 1.35, "auto": false,
		"act": "bolt", "scope": true, "mag": 5, "spare": 25, "reload": 2.7, "hip": 6.5, "walk": 3.0, "air": 6.0, "aim": 0.0, "bloom": [0.0, 0.0, 1.0], "up": 2.0, "side": 0.25,
		"zoom": 0.30, "ads": 0.24, "move": 0.90, "sprint_out": 0.25, "pellets": 1, "power": 1.0},
	{"name": "Pistol", "tag": "PISTOL", "sound": "pistol", "dmg": 34, "low": 22, "near": 14.0, "far": 34.0, "head": 1.7, "legs": 0.85, "cool": 0.155, "auto": false,
		"mag": 12, "spare": 48, "reload": 1.5, "hip": 1.1, "walk": 1.1, "air": 3.4, "aim": 0.14, "bloom": [0.55, 2.6, 8.0], "up": 1.1, "side": 0.30,
		"zoom": 0.82, "ads": 0.12, "move": 1.04, "sprint_out": 0.12, "pellets": 1, "power": 0.3},
	{"name": "SMG", "tag": "SMG", "sound": "smg", "dmg": 22, "low": 13, "near": 11.0, "far": 26.0, "head": 1.5, "legs": 0.9, "cool": 0.075, "auto": true,
		"mag": 32, "spare": 128, "reload": 1.7, "hip": 1.4, "walk": 0.8, "air": 3.0, "aim": 0.24, "bloom": [0.14, 1.9, 8.0], "up": 0.30, "side": 0.24,
		"zoom": 0.82, "ads": 0.13, "move": 1.03, "sprint_out": 0.14, "pellets": 1, "power": 0.2},
	{"name": "Carbine", "tag": "CARBINE", "sound": "carbine", "dmg": 24, "low": 19, "near": 30.0, "far": 60.0, "head": 1.65, "legs": 0.9, "cool": 0.086, "auto": true,
		"mag": 30, "spare": 120, "reload": 1.85, "hip": 1.4, "walk": 1.4, "air": 3.8, "aim": 0.06, "bloom": [0.16, 1.9, 8.0], "up": 0.36, "side": 0.20,
		"zoom": 0.72, "ads": 0.16, "move": 0.97, "sprint_out": 0.18, "pellets": 1, "power": 0.25},
	{"name": "Marksman rifle", "tag": "MARKSMAN", "sound": "marksman", "dmg": 54, "low": 46, "near": 40.0, "far": 80.0, "head": 2.0, "legs": 0.85, "cool": 0.27, "auto": false,
		"dead": 1.5, "mag": 15, "spare": 60, "reload": 2.2, "hip": 3.2, "walk": 2.2, "air": 5.0, "aim": 0.02, "bloom": [0.9, 3.0, 6.0], "up": 1.25, "side": 0.28,
		"zoom": 0.58, "ads": 0.21, "move": 0.93, "sprint_out": 0.22, "pellets": 1, "power": 0.55},
	{"name": "Machine gun", "tag": "MG", "sound": "lmg", "dmg": 27, "low": 22, "near": 26.0, "far": 54.0, "head": 1.5, "legs": 0.9, "cool": 0.098, "auto": true,
		"dead": 1.15, "mag": 100, "spare": 200, "reload": 4.3, "hip": 2.5, "walk": 2.3, "air": 5.0, "aim": 0.15, "bloom": [0.13, 2.2, 6.0], "up": 0.42, "side": 0.36,
		"zoom": 0.80, "ads": 0.29, "move": 0.84, "sprint_out": 0.31, "pellets": 1, "power": 0.35},
	{"name": "Magnum", "tag": "MAGNUM", "sound": "magnum", "dmg": 70, "low": 46, "near": 13.0, "far": 38.0, "head": 1.6, "legs": 0.8, "cool": 0.40, "auto": false,
		"dead": 1.8, "mag": 6, "spare": 36, "reload": 2.45, "hip": 1.5, "walk": 1.3, "air": 4.0, "aim": 0.07, "bloom": [1.2, 3.2, 5.0], "up": 3.1, "side": 0.55,
		"zoom": 0.78, "ads": 0.14, "move": 1.03, "sprint_out": 0.14, "pellets": 1, "power": 0.7},
	{"name": "Auto shotgun", "tag": "AUTO SHOTGUN", "sound": "autoshot", "dmg": 10, "low": 2, "near": 5.5, "far": 16.0, "head": 1.25, "legs": 1.0, "cool": 0.235, "auto": true,
		"dead": 1.15, "mag": 16, "spare": 64, "reload": 2.7, "hip": 4.4, "walk": 0.0, "air": 0.0, "aim": 0.85, "bloom": [0.0, 0.0, 1.0], "up": 1.25, "side": 0.45,
		"zoom": 0.86, "ads": 0.18, "move": 0.91, "sprint_out": 0.24, "pellets": 8, "power": 0.6},
	{"name": "Ray gun", "tag": "RAY GUN", "sound": "raygun", "dmg": 42, "low": 42, "near": 200.0, "far": 201.0, "head": 1.0, "legs": 1.0, "cool": 0.30, "auto": false,
		"burst": [2.6, 34, 8], "dead": 20.0, "mag": 20, "spare": 100, "reload": 2.3, "hip": 1.2, "walk": 1.2, "air": 3.0, "aim": 0.10, "bloom": [0.5, 2.0, 6.0], "up": 1.0, "side": 0.30,
		"zoom": 0.80, "ads": 0.14, "move": 1.02, "sprint_out": 0.15, "pellets": 1, "power": 0.9},
	{"name": "Bullpup rifle", "tag": "BULLPUP", "sound": "bullpup", "dmg": 25, "low": 18, "near": 22.0, "far": 44.0, "head": 1.6, "legs": 0.88, "cool": 0.085, "auto": true,
		"mag": 30, "spare": 120, "reload": 2.1, "hip": 1.3, "walk": 1.3, "air": 3.8, "aim": 0.08, "bloom": [0.18, 2.0, 7.5], "up": 0.44, "side": 0.26,
		"zoom": 0.74, "ads": 0.145, "move": 0.97, "sprint_out": 0.17, "pellets": 1, "power": 0.25},
	{"name": "Battle rifle", "tag": "BATTLE RIFLE", "sound": "battle", "dmg": 40, "low": 34, "near": 34.0, "far": 70.0, "head": 1.6, "legs": 0.85, "cool": 0.15, "auto": true,
		"dead": 1.2, "mag": 20, "spare": 80, "reload": 2.35, "hip": 2.2, "walk": 2.0, "air": 4.6, "aim": 0.06, "bloom": [0.35, 2.6, 6.5], "up": 0.95, "side": 0.42,
		"zoom": 0.70, "ads": 0.20, "move": 0.92, "sprint_out": 0.22, "pellets": 1, "power": 0.45},
	{"name": "PDW", "tag": "PDW", "sound": "pdw", "dmg": 19, "low": 12, "near": 10.0, "far": 24.0, "head": 1.45, "legs": 0.9, "cool": 0.062, "auto": true,
		"mag": 40, "spare": 160, "reload": 1.9, "hip": 1.2, "walk": 0.6, "air": 2.8, "aim": 0.26, "bloom": [0.12, 1.8, 8.5], "up": 0.26, "side": 0.22,
		"zoom": 0.84, "ads": 0.11, "move": 1.05, "sprint_out": 0.12, "pellets": 1, "power": 0.18},
	{"name": "Double barrel", "tag": "DOUBLE BARREL", "sound": "double", "dmg": 16, "low": 3, "near": 7.0, "far": 20.0, "head": 1.25, "legs": 1.0, "cool": 0.22, "auto": false,
		"break": true, "mag": 2, "spare": 28, "reload": 2.3, "hip": 3.0, "walk": 0.0, "air": 0.0, "aim": 0.8, "bloom": [0.0, 0.0, 1.0], "up": 3.2, "side": 0.40,
		"zoom": 0.86, "ads": 0.16, "move": 0.98, "sprint_out": 0.20, "pellets": 10, "power": 1.0},
	{"name": "Machine pistol", "tag": "MACHINE PISTOL", "sound": "mpistol", "dmg": 18, "low": 11, "near": 9.0, "far": 22.0, "head": 1.5, "legs": 0.9, "cool": 0.058, "auto": true,
		"mag": 20, "spare": 80, "reload": 1.6, "hip": 1.4, "walk": 1.0, "air": 3.2, "aim": 0.22, "bloom": [0.2, 2.4, 9.0], "up": 0.38, "side": 0.34,
		"zoom": 0.84, "ads": 0.11, "move": 1.05, "sprint_out": 0.11, "pellets": 1, "power": 0.2},
	{"name": "Hand cannon", "tag": "HAND CANNON", "sound": "cannon", "dmg": 58, "low": 40, "near": 14.0, "far": 36.0, "head": 1.8, "legs": 0.8, "cool": 0.34, "auto": false,
		"dead": 1.6, "mag": 7, "spare": 35, "reload": 1.9, "hip": 1.6, "walk": 1.4, "air": 4.2, "aim": 0.08, "bloom": [1.4, 3.6, 5.0], "up": 3.6, "side": 0.60,
		"zoom": 0.78, "ads": 0.14, "move": 1.02, "sprint_out": 0.13, "pellets": 1, "power": 0.75},
]
## What a reload sounds like: [s on the AK's clock (PH.AK_RELOAD_TIME), sound, dB, true = only after the last round].
const FOLEY := [
	[[0.22, "mag_out", -2.0], [1.10, "mag_in", -1.0], [1.50, "bolt", -1.0, true]],
	[],
	[[0.22, "mag_out", -2.0], [1.10, "mag_in", -1.0], [1.50, "rifle_bolt", -1.0, true]],
	[[0.22, "mag_out", -2.0], [1.10, "mag_in", -1.0], [1.50, "slide", -1.0, true]],
	[[0.22, "mag_out", -2.0], [1.10, "mag_in", -1.0], [1.50, "smg_rack", -1.0, true]],
	[[0.22, "mag_out", -2.0], [1.10, "mag_in", -1.0], [1.46, "bolt_catch", -1.0, true]],
	[[0.22, "mag_out", -1.0], [1.10, "mag_in", 0.0], [1.46, "dmr_rack", -1.0, true]],
	[[0.20, "box_out", -1.0], [1.08, "box_in", 0.0], [1.46, "lmg_rack", -1.0]],
	[[0.17, "wheel_open", -2.0], [0.40, "wheel_cases", -3.0], [1.04, "wheel_load", -2.0], [1.40, "wheel_close", -1.0]],
	[[0.22, "drum_out", -1.0], [1.10, "drum_in", 0.0], [1.46, "shot_rack", -1.0, true]],
	[[0.22, "cell_out", -2.0], [1.10, "cell_in", -1.0], [1.36, "ray_charge", -3.0]],
	[[0.22, "mag_out", -2.0], [1.10, "mag_in", -1.0], [1.50, "bolt", -1.0, true]],
	[[0.22, "mag_out", -1.0], [1.10, "mag_in", 0.0], [1.46, "battle_rack", -1.0, true]],
	[[0.22, "mag_out", -2.0], [1.10, "mag_in", -1.0], [1.50, "smg_rack", -1.0, true]],
	[[0.14, "break_open", -1.0], [0.92, "break_load", -1.0]],
	[[0.22, "mag_out", -2.0], [1.10, "mag_in", -1.0], [1.50, "slide", -1.0, true]],
	[[0.22, "mag_out", -1.0], [1.10, "mag_in", 0.0], [1.48, "cannon_rack", -1.0, true]],
]
const LINES := ["Steady and strong at any range", "One blast up close, nothing far away", "One shot to the chest is enough", "Quick to draw when the rest is empty", "Fast and light, best close by",
	"Fast, calm and true a long way off", "Two to the chest, one to the head", "A hundred rounds and slow feet", "Six shots, and every one counts",
	"As fast as you can pull it, up close", "Goes off where it lands. Mind yourself",
	"Short, quick and hungry up close", "Three to the chest, if you can hold it down", "Forty rounds and quick feet", "Two barrels, two chances",
	"A sidearm that never stops", "Two to drop anyone. Hold on tight"]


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


static func gun_name(gun: int) -> String:
	return str(of(gun)["name"])


## What each gun (by its number) is called once it has come out of the forge in the zombie mode (1.31.0).
const FORGED := ["Red Tempest", "Grave Digger", "Long Goodbye", "Last Word", "Hornet Swarm", "Storm Caller", "Judge and Jury",
	"Iron Monsoon", "Hand of Doom", "Meat Grinder", "Star Breaker", "Wasp Nest", "Thunderclap", "Buzz Saw", "Twin Fangs", "Spitfire", "Big Iron"]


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
