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
const COUNT := 5
const PRIMARY := [AK, SMG, SHOTGUN, SNIPER] # what number keys 1-4 pick

## dmg: to the body, up close; from `near` to `far` metres it falls to `low`. head: times that for a head. legs: times that below the hips.
## cool: s between shots. auto: keeps firing. mag / spare: rounds in it / carried (a fresh life). reload: s (the shotgun: one shell).
## hip / walk / air: degrees the shots stray (standing, at a run, off the floor), aim: share of it with the gun at the eye.
## bloom: degrees every shot adds, the most of it, back per second. up / side: what a shot does to the view (degrees).
## zoom: the picture's share of the normal view when aiming. ads: s to bring it up. move: how quick one is with it.
## sprint_out: s from a sprint until it shoots.
const GUNS := [
	{"name": "AK-47", "tag": "AK", "sound": "ak", "dmg": 29, "low": 22, "near": 24.0, "far": 48.0, "head": 1.65, "legs": 0.85, "cool": 0.12, "auto": true,
		"mag": 30, "spare": 120, "reload": 1.95, "hip": 1.5, "walk": 1.6, "air": 4.0, "aim": 0.10, "bloom": [0.22, 2.2, 7.0], "up": 0.52, "side": 0.30,
		"zoom": 0.76, "ads": 0.17, "move": 0.95, "sprint_out": 0.19, "pellets": 1, "power": 0.3},
	{"name": "Shotgun", "tag": "SHOTGUN", "sound": "shotgun", "dmg": 15, "low": 3, "near": 6.0, "far": 18.0, "head": 1.25, "legs": 1.0, "cool": 0.82, "auto": false,
		"mag": 6, "spare": 30, "reload": 0.48, "hip": 3.4, "walk": 0.0, "air": 0.0, "aim": 0.85, "bloom": [0.0, 0.0, 1.0], "up": 2.2, "side": 0.25,
		"zoom": 0.86, "ads": 0.15, "move": 0.97, "sprint_out": 0.20, "pellets": 9, "power": 0.8},
	{"name": "Sniper rifle", "tag": "SNIPER", "sound": "sniper", "dmg": 100, "low": 100, "near": 200.0, "far": 201.0, "head": 2.0, "legs": 0.75, "cool": 1.35, "auto": false,
		"mag": 5, "spare": 25, "reload": 2.7, "hip": 6.5, "walk": 3.0, "air": 6.0, "aim": 0.0, "bloom": [0.0, 0.0, 1.0], "up": 2.0, "side": 0.25,
		"zoom": 0.30, "ads": 0.24, "move": 0.90, "sprint_out": 0.25, "pellets": 1, "power": 1.0},
	{"name": "Pistol", "tag": "PISTOL", "sound": "pistol", "dmg": 34, "low": 22, "near": 14.0, "far": 34.0, "head": 1.7, "legs": 0.85, "cool": 0.155, "auto": false,
		"mag": 12, "spare": 48, "reload": 1.5, "hip": 1.1, "walk": 1.1, "air": 3.4, "aim": 0.14, "bloom": [0.55, 2.6, 8.0], "up": 1.1, "side": 0.30,
		"zoom": 0.82, "ads": 0.12, "move": 1.04, "sprint_out": 0.12, "pellets": 1, "power": 0.3},
	{"name": "SMG", "tag": "SMG", "sound": "smg", "dmg": 22, "low": 13, "near": 11.0, "far": 26.0, "head": 1.5, "legs": 0.9, "cool": 0.075, "auto": true,
		"mag": 32, "spare": 128, "reload": 1.7, "hip": 1.4, "walk": 0.8, "air": 3.0, "aim": 0.24, "bloom": [0.14, 1.9, 8.0], "up": 0.30, "side": 0.24,
		"zoom": 0.82, "ads": 0.13, "move": 1.03, "sprint_out": 0.14, "pellets": 1, "power": 0.2},
]
const LINES := ["Steady and strong at any range", "One blast up close, nothing far away", "One shot to the chest or the head is enough", "Quick to draw, hits harder than you think", "Fast and light, best close by"]


static func of(gun: int) -> Dictionary:
	return GUNS[clampi(gun, 0, COUNT - 1)]


static func gun_name(gun: int) -> String:
	return str(of(gun)["name"])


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
