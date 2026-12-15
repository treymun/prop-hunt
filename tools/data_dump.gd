extends SceneTree
## Writes out the game's data as text: every map's layout (before and after MapDressing) and every table that has one entry per
## gun. Run it before and after moving data around (1.31.2: the maps to scripts/maps/, the guns to scripts/guns/): the two
## files must be the same, byte for byte, or the move changed the game.
##   godot --headless --path . -s tools/data_dump.gd -- --out=C:/somewhere/dump.txt [--only=maps|guns]


func _initialize() -> void:
	var out := ""
	var only := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
		elif a.begins_with("--only="):
			only = a.substr(7)
	var text := PackedStringArray()
	if only != "guns":
		for i in MapBuilder.count():
			text.append("map %d base: %s" % [i, var_to_str(MapBuilder.base_def(i))])
			text.append("map %d: %s" % [i, var_to_str(MapBuilder.defs()[i])])
	if only != "maps":
		for t in _gun_tables():
			text.append("%s: %s" % [t[0], var_to_str(t[1])])
			text.append("%s key order: %s" % [t[0], _order(t[1])]) # (var_to_str sorts a dictionary's keys)
	var all := "\n".join(text)
	if out != "":
		var f := FileAccess.open(out, FileAccess.WRITE)
		f.store_string(all)
		f.close()
	print("[PH] data dump: %d lines, %d bytes, sha256 %s" % [text.size(), all.length(), all.sha256_text()])
	quit()


## Every table with one entry per gun (or keyed by gun number), by the name it had before scripts/guns/.
func _gun_tables() -> Array:
	return [["Arsenal.GUNS", Arsenal.GUNS], ["Arsenal.FOLEY", Arsenal.FOLEY], ["Arsenal.LINES", Arsenal.LINES],
		["Arsenal.FORGED", Arsenal.FORGED], ["Arsenal.SLOTS", Arsenal.SLOTS], ["Arsenal.PRIMARY", Arsenal.PRIMARY],
		["Arsenal.SIDEARMS", Arsenal.SIDEARMS], ["Arsenal.BY_RULE", Arsenal.BY_RULE], ["Arsenal.PROP_HUNT", Arsenal.PROP_HUNT],
		["Weapons.NAMES", Weapons.NAMES], ["Weapons.MUZZLES", Weapons.MUZZLES], ["Weapons.HANDLES", Weapons.HANDLES],
		["Weapons.OPTICS", Weapons.OPTICS], ["Firefight.LOUD", _or(Firefight.LOUD, GunBook.part("SHOT", "loud"))], ["Firefight.TRACER", _or(Firefight.TRACER, GunBook.part("SHOT", "tracer"))],
		["HunterBody.HELD_AT", HunterBody.HELD_AT], ["HunterBody.HOLD", HunterBody.HOLD], ["HunterBody.MAG_HOLD", HunterBody.MAG_HOLD],
		["HunterBody.SHOT_KICK", HunterBody.SHOT_KICK], ["ViewGun.HIP", ViewGun.HIP], ["ViewGun.HIP_ROT", ViewGun.HIP_ROT],
		["ViewGun.AIM", ViewGun.AIM], ["ViewGun.AIM_ROT", ViewGun.AIM_ROT], ["ViewGun.LOW", ViewGun.LOW], ["ViewGun.PORT", ViewGun.PORT],
		["ViewGun.KICK", ViewGun.KICK], ["ViewGun.KICK_HZ", ViewGun.KICK_HZ], ["ViewGun.KICK_DAMP", ViewGun.KICK_DAMP],
		["ViewGun.PUNCH", ViewGun.PUNCH], ["ViewGun.MAG_LIP", ViewGun.MAG_LIP], ["ViewGun.MAG_TILT", ViewGun.MAG_TILT],
		["ViewGun.MAG_FALL", ViewGun.MAG_FALL], ["ViewGun.RELOAD_MORE", ViewGun.RELOAD_MORE], ["ViewGun.WING", ViewGun.WING],
		["BuyMenu.ITEMS", _or(BuyMenu.ITEMS, GunBook.buy_items(BuyMenu.GEAR))], ["BuyMenu.KILL_BY", _or(BuyMenu.KILL_BY, GunBook.kill_pays())], ["Loadouts.CUSTOM_GUNS", Loadouts.CUSTOM_GUNS],
		["Loadouts.SIDEARMS", Loadouts.SIDEARMS], ["HordeBot.LIKES", _or(HordeBot.LIKES, GunBook.listed("zombie_bots"))]]


## Firefight, BuyMenu and HordeBot name the Net autoload, which a -s tool does not have: their static tables stay empty here, so read
## them the way those scripts build them.
func _or(v: Variant, built: Variant) -> Variant:
	return built if v == null or ((v is Array or v is Dictionary) and v.is_empty()) else v


## The keys of every dictionary inside, in their own order.
func _order(v: Variant) -> String:
	if v is Dictionary:
		var parts := PackedStringArray()
		for k in v:
			parts.append("%s(%s)" % [str(k), _order(v[k])])
		return "{" + " ".join(parts) + "}"
	if v is Array:
		var parts := PackedStringArray()
		for x in v:
			parts.append(_order(x))
		return "[" + "".join(parts) + "]"
	return ""
