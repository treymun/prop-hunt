extends SceneTree
## Checks the gun files (1.31.2, scripts/guns/, GunBook): every entry there and of the right kind, each gun's number its place in
## GunBook.FILES, no two guns in the same place of a list, and its model, hand grips and sounds there. One line per problem,
## then "[PH] gun check: OK (N guns)" or "[PH] gun check: N problems". Smoke X runs it; run it after adding or changing a gun.
##   godot --headless --path . -s tools/gun_check.gd

const STATS_NEED := ["name", "tag", "sound", "dmg", "low", "near", "far", "head", "legs", "cool", "auto", "mag", "spare", "reload",
	"hip", "walk", "air", "aim", "bloom", "up", "side", "zoom", "ads", "move", "sprint_out", "pellets", "power", "pen"]
const STATS_MAY := ["scope", "act", "shells", "burst", "dead", "break"]
const VIEW_NEED := ["hip", "hip_rot", "aim", "aim_rot", "low", "port", "kick", "kick_hz", "kick_damp", "punch", "mag_lip",
	"mag_tilt", "mag_fall", "reload_more", "wing"]
const VIEW_MAY := ["elbow_l"] # (1.37.0: guns whose left hand holds the handguard from its side)
const BODY_NEED := ["held_at", "hold", "mag_hold", "shot_kick"]
const SHOT_NEED := ["loud", "tracer"]
const LISTS_NEED := ["slot", "primary", "sidearm", "rule", "prop_hunt", "custom", "zombie_bots"]
const BUY_NEED := ["place", "id", "name", "price", "shelf", "line"]

var problems := PackedStringArray()


func _initialize() -> void:
	var files := GunBook.FILES
	if Arsenal.COUNT != files.size():
		_bad("Arsenal.COUNT is %d but GunBook.FILES has %d guns" % [Arsenal.COUNT, files.size()])
	var seen := {} # list key -> {place: gun}
	var buy_rows := {}
	for i in files.size():
		var c: Dictionary = (files[i] as Script).get_script_constant_map()
		var who := "%s (gun %d)" % [(files[i] as Script).resource_path.get_file(), i]
		for k in ["ID", "MODEL", "STATS", "LINE", "FORGED", "FOLEY", "MUZZLE", "HANDLE", "OPTIC", "VIEW", "BODY", "SHOT", "LISTS", "BUY"]:
			if not c.has(k):
				_bad("%s: no %s" % [who, k])
		if not c.has("ID") or int(c["ID"]) != i:
			_bad("%s: ID is %s, but it is number %d in GunBook.FILES" % [who, str(c.get("ID")), i])
		if not c.has("STATS") or not c.has("VIEW") or not c.has("BODY") or not c.has("LISTS") or not c.has("BUY"):
			continue
		_keys(who + " STATS", c["STATS"], STATS_NEED, STATS_MAY)
		_keys(who + " VIEW", c["VIEW"], VIEW_NEED, VIEW_MAY)
		_keys(who + " BODY", c["BODY"], BODY_NEED, [])
		_keys(who + " SHOT", c["SHOT"], SHOT_NEED, [])
		_keys(who + " LISTS", c["LISTS"], LISTS_NEED, [])
		if not (c["MUZZLE"] is Vector3):
			_bad("%s: MUZZLE is not a Vector3" % who)
		if not (c["HANDLE"] as Array).is_empty() and (c["HANDLE"] as Array).size() != 4:
			_bad("%s: HANDLE needs [knob, travel, hand, flies back] or []" % who)
		if not (c["OPTIC"] as Array).is_empty() and (c["OPTIC"] as Array).size() != 3:
			_bad("%s: OPTIC needs [middle, size, \"dot\"/\"holo\"] or []" % who)
		# its model, grips and sounds
		var model := Weapons.GUN_MODEL_DIR + str(c["MODEL"]).to_lower() + ".glb"
		if not ResourceLoader.exists(model) and i >= 5: # (the first five can still be built from parts, Weapons._parts)
			_bad("%s: no model %s" % [who, model])
		var hold := str(c["BODY"].get("hold", ""))
		for g in [hold + "_left", hold + "_right", str(c["BODY"].get("mag_hold", ""))]:
			if not HandPoses.GRIP.has(g):
				_bad("%s: HandPoses.GRIP has no \"%s\" (tools/blender/write_poses.py)" % [who, g])
		var sound := str(c["STATS"].get("sound", ""))
		for s in [sound, sound + "_distant"]:
			if not Sfx.CATALOG.has(s):
				_bad("%s: Sfx.CATALOG has no \"%s\"" % [who, s])
		for step: Variant in c["FOLEY"]:
			if not step is Array or (step as Array).size() < 3 or not Sfx.CATALOG.has(str(step[1])):
				_bad("%s: FOLEY step %s is not [s, a sound of Sfx.CATALOG, dB]" % [who, str(step)])
		# places in the lists of several guns
		for k: String in LISTS_NEED:
			var at: Variant = c["LISTS"].get(k, -1)
			var key: Variant = str(at) if k == "slot" else int(at)
			if (k == "slot" and int((at as Array)[0]) < 0) or (k != "slot" and int(at) < 0):
				continue
			if k == "rule" and GunBook.RULE_SPECIAL.has(int(at)):
				_bad("%s: rule %d is taken by GunBook.RULE_SPECIAL" % [who, int(at)])
			if not seen.has(k):
				seen[k] = {}
			if seen[k].has(key):
				_bad("%s: its place %s in LISTS %s is gun %d's" % [who, str(key), k, seen[k][key]])
			seen[k][key] = i
		var buy: Dictionary = c["BUY"]
		if not buy.is_empty():
			_keys(who + " BUY", buy, BUY_NEED, ["kill_pays"])
			if buy_rows.has(int(buy.get("place", -1))):
				_bad("%s: BUY place %s is gun %d's" % [who, str(buy.get("place")), buy_rows[int(buy.get("place", -1))]])
			buy_rows[int(buy.get("place", -1))] = i
	# lists with no gaps (their numbers run 0, 1, 2 ...; the rule values also skip GunBook.RULE_SPECIAL)
	for k in ["primary", "sidearm", "prop_hunt", "custom", "zombie_bots"]:
		for n in seen.get(k, {}).size():
			if not seen[k].has(n):
				_bad("LISTS %s: no gun at place %d" % [k, n])
	var rules: Dictionary = seen.get("rule", {})
	for n in rules.size() + GunBook.RULE_SPECIAL.size():
		if not rules.has(n) and not GunBook.RULE_SPECIAL.has(n):
			_bad("LISTS rule: no gun has rule value %d" % n)
	if problems.is_empty():
		print("[PH] gun check: OK (%d guns)" % files.size())
	else:
		print("[PH] gun check: %d problems" % problems.size())
	quit(0 if problems.is_empty() else 1)


func _keys(who: String, d: Variant, need: Array, may: Array) -> void:
	if not d is Dictionary:
		_bad("%s is not a dictionary" % who)
		return
	for k in need:
		if not (d as Dictionary).has(k):
			_bad("%s: no \"%s\"" % [who, k])
	for k in d:
		if not need.has(k) and not may.has(k):
			_bad("%s: unknown \"%s\" (a typo?)" % [who, k])


func _bad(line: String) -> void:
	problems.append(line)
	print("[PH] gun check: " + line)
