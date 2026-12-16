class_name GunBook
extends RefCounted
## One file per gun (1.31.2): scripts/guns/<model>.gd holds everything the game knows about that gun. FILES is in gun-number
## order: append only, a gun's number is its place here (player.weapon, saved classes and settings, the network all use it).
## The tables the rest of the game reads (Arsenal.GUNS, ViewGun.HIP, Weapons.MUZZLES, BuyMenu.ITEMS, ...) are built from these
## files the first time they are used, so no other script changes when a gun's numbers do.
##
## A new gun: copy the file of the gun most like it, give it the next ID, add it at the end of FILES and its name in Arsenal
## (const NAME := its number; COUNT + 1), then change what differs. Its model goes to assets/guns/<model>.glb (tools/blender),
## its hand grips to HandPoses (tools/blender/write_poses.py), its sounds to Sfx.CATALOG and assets/sfx/README.md.
## tools/gun_check.gd (smoke X) says what is missing or does not fit. Moving gun data around: tools/data_dump.gd before and
## after must give the same file.
##
## The entries of a gun file ([] or {} = has none):
## ID: its number. MODEL: the model's file name (Weapons.NAMES) and the node's name.
## STATS (Arsenal.GUNS), what it does in a fight:
##   dmg: to the body, up close; from `near` to `far` metres it falls to `low`. head: times that for a head. legs: times that below the hips.
##   cool: s between shots. auto: keeps firing. mag / spare: rounds in it / carried (a fresh life). reload: s (the shotgun: one shell).
##   hip / walk / air: degrees the shots stray (standing, at a run, off the floor), aim: share of it with the gun at the eye.
##   bloom: degrees every shot adds, the most of it, back per second. up / side: what a shot does to the view (degrees).
##   zoom: the picture's share of the normal view when aiming. ads: s to bring it up. move: how quick one is with it.
##   sprint_out: s from a sprint until it shoots. pen (1.32.0): share of a hit that goes through a vest or helmet (Bomb).
##   Only some have: scope (the picture fills with it), act ("pump" / "bolt": worked by hand after every shot), shells (loaded one by one),
##   burst: [metres, damage in the middle, at the edge] of what goes off where it hits, dead: times the damage to what should be dead already.
## LINE (Arsenal.LINES): its one line in the menus. FORGED (Arsenal.FORGED): its name once forged at the Gun Forge (Zombies).
## FOLEY (Arsenal.FOLEY): the sounds of a reload, [s on the AK's clock (PH.AK_RELOAD_TIME), sound, dB, true = only after the last round].
## MUZZLE (Weapons.MUZZLES): where shots and the flash come from, in the gun's own space.
## HANDLE (Weapons.HANDLES): its charging handle, [the middle of the knob, how far it comes back, whose hand pulls it (1 = the
##   right one), does it fly back with every shot]. OPTIC (Weapons.OPTICS): [the middle of the sight's window, its size, "dot" / "holo"].
## VIEW (ViewGun, the gun in one's own hands): hip / hip_rot (at the hip, degrees), aim / aim_rot (at the eye), low (lowered),
##   port (where shells fly out), kick (the recoil spring: [back, up, pitch, roll, yaw]), kick_hz / kick_damp (how it settles),
##   punch (the view's jolt), mag_lip / mag_tilt / mag_fall (the magazine coming out), reload_more (extra reload motion),
##   wing (ViewGun.WING: the stock folded out of the way, degrees).
## BODY (HunterBody, the gun in a body's hands, seen by others): held_at, hold (its grips in HandPoses), mag_hold, shot_kick.
## SHOT (Firefight): loud (dB of its shot), tracer (the colour of its tracer).
## LISTS, its place in the lists of several guns (-1 = not in it): slot ([group, place] in Arsenal.SLOTS, the number keys),
##   primary (Arsenal.PRIMARY), sidearm (Arsenal.SIDEARMS and Loadouts.SIDEARMS), rule (Arsenal.BY_RULE: its value of the match
##   rule "guns"; append only), prop_hunt (Arsenal.PROP_HUNT), custom (Loadouts.CUSTOM_GUNS: may go in a custom class),
##   zombie_bots (HordeBot.LIKES: what Zombies bots like to buy).
## BUY (BuyMenu.ITEMS, the Bomb buy menu): place (its row), id, name, price, shelf (BuyMenu.CATS), line; kill_pays (BuyMenu.KILL_BY:
##   what a kill with it pays). {} = not sold.

const FILES := [
	preload("res://scripts/guns/ak47.gd"),
	preload("res://scripts/guns/shotgun.gd"),
	preload("res://scripts/guns/sniper.gd"),
	preload("res://scripts/guns/pistol.gd"),
	preload("res://scripts/guns/smg.gd"),
	preload("res://scripts/guns/carbine.gd"),
	preload("res://scripts/guns/marksman.gd"),
	preload("res://scripts/guns/lmg.gd"),
	preload("res://scripts/guns/magnum.gd"),
	preload("res://scripts/guns/autoshot.gd"),
	preload("res://scripts/guns/raygun.gd"),
	preload("res://scripts/guns/bullpup.gd"),
	preload("res://scripts/guns/battle.gd"),
	preload("res://scripts/guns/pdw.gd"),
	preload("res://scripts/guns/double.gd"),
	preload("res://scripts/guns/mpistol.gd"),
	preload("res://scripts/guns/cannon.gd"),
	preload("res://scripts/guns/coil.gd"), # (1.33.0: the wonder weapons)
	preload("res://scripts/guns/cryo.gd"),
	preload("res://scripts/guns/tide.gd"),
]
## The match rule "guns" values that are not one gun (Arsenal.BY_RULE): their place there and the number they stand for.
const RULE_SPECIAL := {0: -1, 6: -2, 13: -3, 14: -4}


## That entry of every gun, by gun number.
static func column(key: String) -> Array:
	var out := []
	for f: Script in FILES:
		out.append(f.get_script_constant_map()[key])
	return out


## One part of an entry (VIEW, BODY, SHOT) of every gun.
static func part(key: String, sub: String) -> Array:
	var out := []
	for f: Script in FILES:
		out.append(f.get_script_constant_map()[key][sub])
	return out


## Gun number -> entry, for the guns that have one (HANDLE, OPTIC, VIEW wing).
static func keyed(key: String, sub := "") -> Dictionary:
	var out := {}
	for i in FILES.size():
		var v: Variant = FILES[i].get_script_constant_map()[key]
		if sub != "":
			v = v[sub]
		if not (v is Array and v.is_empty()):
			out[i] = v
	return out


## The guns in that list (LISTS), in its order.
static func listed(key: String) -> Array:
	var at := {}
	for i in FILES.size():
		var n := int(FILES[i].get_script_constant_map()["LISTS"][key])
		if n >= 0:
			at[n] = i
	var out := []
	for n in range(at.size()):
		out.append(at[n])
	return out


## Arsenal.SLOTS: the guns of each number key.
static func slots() -> Array:
	var out := []
	for i in FILES.size():
		var s: Array = FILES[i].get_script_constant_map()["LISTS"]["slot"]
		if int(s[0]) < 0:
			continue
		while out.size() <= int(s[0]):
			out.append([])
		while out[int(s[0])].size() <= int(s[1]):
			out[int(s[0])].append(-1)
		out[int(s[0])][int(s[1])] = i
	return out


## Arsenal.BY_RULE: the gun of each value of the match rule "guns".
static func rules() -> Array:
	var out := []
	for i in FILES.size():
		var n := int(FILES[i].get_script_constant_map()["LISTS"]["rule"])
		if n < 0:
			continue
		while out.size() <= n:
			out.append(null)
		out[n] = i
	for n: int in RULE_SPECIAL:
		while out.size() <= n:
			out.append(null)
		out[n] = RULE_SPECIAL[n]
	return out


## BuyMenu.ITEMS: the guns on sale in their rows, and the gear (rows not taken by a gun, in its order).
static func buy_items(gear: Array) -> Array:
	var rows := {}
	for i in FILES.size():
		var b: Dictionary = FILES[i].get_script_constant_map()["BUY"]
		if not b.is_empty():
			rows[int(b["place"])] = [b["id"], b["name"], b["price"], b["shelf"], i, b["line"]]
	var out := []
	var g := 0
	for n in rows.size() + gear.size():
		if rows.has(n):
			out.append(rows[n])
		else:
			out.append(gear[g])
			g += 1
	return out


## BuyMenu.KILL_BY: what a kill pays with the guns that pay their own amount.
static func kill_pays() -> Dictionary:
	var out := {}
	for i in FILES.size():
		var b: Dictionary = FILES[i].get_script_constant_map()["BUY"]
		if b.has("kill_pays"):
			out[i] = b["kill_pays"]
	return out
