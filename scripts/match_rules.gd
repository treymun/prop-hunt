class_name MatchRules
extends RefCounted
## What whoever runs the match can change about each mode (1.30.0): one table, and everything reads it: the Match page of the
## menu, /rule in the chat, what the server lets through, what is saved, and the modes themselves (game.rule(key)).
##
## A rule is known as "mode/key" ("tdm/health"). game.rules (synced) holds what was chosen, only where it is not the standard;
## game.now_rules (synced) is the copy the running round plays by: {key: value}, so nothing changes in the middle of one.
## To add one: a line here, and game.rule("key") where it counts.

enum { NUMBER, SWITCH, CHOICE }

const HEAL := ["Never", "Slowly", "Normal", "Quickly"]
const HEAL_WAIT := [0.0, 7.0, 4.5, 2.0] # s without a hit (Normal = PH.FIGHT_HEAL_WAIT)...
const HEAL_RATE := [0.0, 22.0, 45.0, 90.0] # ...and then this much a second (Normal = PH.FIGHT_HEAL)
const AMMO := ["Normal", "Never runs out", "Never runs out, no reloading"]
const GUNS := ["Everybody chooses", "AK-47", "SMG", "Shotgun", "Sniper rifle", "Pistol", "A surprise every time", "Carbine", "Marksman rifle", "Machine gun",
	"Magnum", "Auto shotgun", "Ray gun", "Classes", "Buy menu", "Bullpup", "Battle rifle", "PDW", "Double barrel", "Machine pistol", "Hand cannon"] # (Arsenal.BY_RULE; saved as a number: only append)
const BUY := 14 # "Buy menu": Bomb's standard (BuyMenu); "Classes" (Loadouts.RULE) is the other shooter modes' (1.31.0)
const LEVELS := ["Easy", "Normal", "Hard", "Nightmare"]
const LEVEL_HEALTH := [0.65, 1.0, 1.45, 2.1] # of the dead...
const LEVEL_CLAWS := [0.6, 1.0, 1.35, 1.8] # ...and what they do to you
const PACES := ["Slow", "Normal", "Fast"]
const PACE := [0.72, 1.0, 1.25]
const GIFTS := ["None", "Normal", "Many"]
const GIFT_LUCK := [0.0, 1.0, 3.0]
const STYLES := ["Classic", "Modern"] # (1.35.1) Zombies: as the old games play (the standard), or as 1.33 to 1.35 did (Horde.classic)

## Party presets (1.32.0): one press on the Match page sets the game, its rules (the rest back to the standard) and the world.
const PRESETS := [
	{"name": "Snipers & moon jumps", "line": "Free for all with sniper rifles, low gravity", "mode": 2,
		"rules": {"guns": 4, "goal": 20}, "world": {"low_gravity": true, "night": false}},
	{"name": "Fast chaos props", "line": "Prop hunt: quick props with lots of decoys and thrown voices", "mode": 0,
		"rules": {"prop_speed": 120, "decoys": 4, "throws": 5, "quiet": 30}, "world": {"low_gravity": false}},
	{"name": "Hardcore one-tap", "line": "Team deathmatch: little health, no healing, head shots only", "mode": 1,
		"rules": {"health": 50, "heal": 0, "heads": true}, "world": {"low_gravity": false}},
	{"name": "Zombie blitz", "line": "Zombies: fast, many, and money to spend from the start", "mode": 5,
		"rules": {"pace": 2, "many": 150, "cash": 3000}, "world": {"low_gravity": false}},
	{"name": "Pistol bomb", "line": "Bomb with pistols only and little money", "mode": 4,
		"rules": {"guns": 5, "money": 400}, "world": {"low_gravity": false, "night": false}},
	{"name": "Night of the hunt", "line": "Prop hunt at night: fakes cost hunters double, props sneak a bit faster", "mode": 0,
		"rules": {"penalty": 200, "prop_speed": 110}, "world": {"low_gravity": false, "night": true}},
	{"name": "Zombies: Classic", "line": "Zombies as the old games played: two claws and you are down, they trail you in a crowd, rounds keep growing", "mode": 5,
		"rules": {}, "world": {"low_gravity": false}}, # (1.35.1: the standard)
	{"name": "Zombies: Modern", "line": "Zombies as up to 1.35: they surround you and leap, a counter, the pickup, more points", "mode": 5,
		"rules": {"style": 1, "rest": 8, "bleed": 35, "exfil": true, "counter": true}, "world": {"low_gravity": false}},
]

static var _all: Array = [] # mode -> its rules, in the order the menu shows them
static var _by_key: Array = [] # mode -> {key: rule}


## The rules of a mode: [{"key", "text", "kind", "std", NUMBER: "lo", "hi", "step", "unit", "zero" (what 0 is called); CHOICE: "names"}].
static func of(mode: int) -> Array:
	if _all.is_empty():
		_make()
	return _all[clampi(mode, 0, _all.size() - 1)]


static func _num(key: String, text: String, std: float, lo: float, hi: float, step: float, unit := "", zero := "") -> Dictionary:
	return {"key": key, "text": text, "kind": NUMBER, "std": std, "lo": lo, "hi": hi, "step": step, "unit": unit, "zero": zero}


static func _yes(key: String, text: String, std := false) -> Dictionary:
	return {"key": key, "text": text, "kind": SWITCH, "std": std}


static func _pick(key: String, text: String, std: int, names: Array) -> Dictionary:
	return {"key": key, "text": text, "kind": CHOICE, "std": std, "names": names}


static func _make() -> void:
	var prop := [
		_num("hunter_health", "Health of a hunter", PH.PLAYER_HEALTH, 25, 300, 25),
		_num("prop_health", "Health of a prop", 100, 25, 300, 25, " %"),
		_num("penalty", "What shooting a fake costs a hunter", 100, 0, 300, 25, " %", "nothing"),
		_num("hunter_speed", "How fast hunters run", 100, 60, 150, 5, " %"),
		_num("prop_speed", "How fast props run", 100, 60, 150, 5, " %"),
		_num("scanner", "Scanner, times a round", PH.SCANNER_USES, 0, 8, 1, "", "none"),
		_num("grenades", "Grenades of a hunter", PH.GRENADE_USES, 0, 5, 1, "", "none"),
		_num("decoys", "Decoys of a prop", PH.CLONE_USES, 0, 5, 1, "", "none"),
		_num("throws", "Thrown voices of a prop", PH.THROW_USES, 0, 6, 1, "", "none"),
		_num("quiet", "A quiet prop gives itself away after", PH.AUTO_TAUNT_INTERVAL, 0, 120, 15, " s", "never"),
	]
	var shared := [ # every mode with guns
		_num("health", "Health", PH.FIGHT_HEALTH, 25, 300, 25),
		_pick("heal", "Health comes back", 2, HEAL),
		_num("speed", "How fast everybody runs", 100, 60, 150, 5, " %"),
		_pick("ammo", "Ammo", 0, AMMO),
		_yes("heads", "Only shots to the head count"),
	]
	var fight := shared + [
		_pick("guns", "Guns", Loadouts.RULE, GUNS),
		_num("grenades", "Grenades", 1, 0, 4, 1, "", "none"),
		_yes("streaks", "Score streaks", true), # (1.34.0; never in Bomb)
	]
	var bought := shared + [ # Bomb: guns are bought (1.31.0)
		_pick("guns", "Guns", BUY, GUNS),
		_num("money", "Money to start with", BuyMenu.START, 0, 16000, 100, " $"),
		_num("grenades", "Free grenades", 0, 0, 4, 1, "", "none"),
	]
	var back := [
		_num("respawn", "Back in the fight after", PH.FIGHT_RESPAWN, 1, 15, 0.5, " s"),
		_num("shield", "Safe after coming back", PH.FIGHT_SHIELD, 0, 5, 0.2, " s", "not at all"),
	]
	var friends := [_yes("friendly", "You can hurt your own side")]
	_all = [
		prop,
		[_num("goal", "Kills to win", 0, 0, 150, 5, "", "automatic (fits the number of players)"), _num("time", "Time limit", PH.TDM_TIME / 60.0, 1, 30, 1, " min")] + back + fight + friends,
		[_num("goal", "Kills to win", 0, 0, 100, 5, "", "automatic (fits the number of players)"), _num("time", "Time limit", PH.FFA_TIME / 60.0, 1, 30, 1, " min")] + back + fight,
		[_num("goal", "Points to win", RoomFight.GOAL, 30, 400, 10), _num("time", "Time limit", RoomFight.TIME / 60.0, 1, 30, 1, " min"),
			_num("stay", "The room changes every", RoomFight.STAY, 15, 180, 5, " s")] + back + fight + friends,
		[_num("goal", "Rounds to win", BombFight.GOAL, 1, 10, 1), _num("swap", "Rounds until the sides change", BombFight.SWAP, 1, 10, 1),
			_num("time", "Time for a round", BombFight.TIME, 40, 300, 10, " s"), _num("fuse", "The bomb goes off after", BombFight.FUSE, 15, 90, 5, " s"),
			_num("plant", "Planting it takes", BombFight.ARM, 1, 10, 0.2, " s"), _num("defuse", "Defusing it takes", BombFight.CUT, 1, 15, 0.5, " s")] + bought + friends,
		[_pick("style", "How it plays (maps made for Zombies)", 0, STYLES), # (1.35.1)
			_pick("level", "Difficulty", 1, LEVELS), _num("start", "First round", 1, 1, 30, 1), _num("last", "Rounds to survive", 0, 0, 50, 1, "", "as many as you can"),
			_num("many", "How many there are", 100, 50, 200, 10, " %"), _pick("pace", "How fast they are", 1, PACES),
			_yes("brutes", "Bosses and big ones", true), _num("rest", "Pause between two rounds", Horde.BREAK, 3, 60, 1, " s"),
			_num("cash", "Points to start with", Horde.START_CASH, 0, 20000, 500), _num("pay", "Points for hits and kills", 100, 50, 300, 25, " %"),
			_yes("doors", "Every way is open from the start"), _pick("gifts", "Presents", 1, GIFTS), _num("drinks", "Drinks one can hold at once", 4, 0, 6, 1, "", "none"),
			_num("bleed", "Time to help somebody up", Horde.BLEED, 10, 90, 5, " s"), _yes("power", "The power is on from the start"),
			_yes("exfil", "Classic: a pickup now and then, to get out"), _yes("counter", "Classic: show how many are left")] + shared, # (1.35.1; always in Modern)
	]
	for list: Array in _all:
		var d := {}
		for r: Dictionary in list:
			d[r["key"]] = r
		_by_key.append(d)


static func find(mode: int, key: String) -> Dictionary:
	of(mode)
	return _by_key[mode].get(key, {}) if mode >= 0 and mode < _by_key.size() else {}


## "tdm/health" -> [PH.Mode.TDM, "health"], [] = there is no such rule.
static func split(path: String) -> Array:
	var at := path.find("/")
	if at < 1:
		return []
	var mode := PH.MODE_KEYS.find(path.substr(0, at))
	var key := path.substr(at + 1)
	return [mode, key] if mode >= 0 and not find(mode, key).is_empty() else []


static func path(mode: int, key: String) -> String:
	return "%s/%s" % [PH.MODE_KEYS[mode], key]


## A value as the game may use it (null = no such thing): whatever a client, a file or the chat says goes through here.
static func checked(rule: Dictionary, value: Variant) -> Variant:
	if rule.is_empty() or not (value is bool or value is int or value is float) or (value is float and not is_finite(value)):
		return null
	match int(rule["kind"]):
		SWITCH:
			return bool(value)
		CHOICE:
			return clampi(int(value), 0, (rule["names"] as Array).size() - 1)
	return clampf(snappedf(float(value), float(rule["step"])), float(rule["lo"]), float(rule["hi"]))


static func standard(rule: Dictionary, value: Variant) -> bool:
	return is_equal_approx(float(value), float(rule["std"]))


## `rules` with one of them changed (a new dictionary: the old one may be on its way to somebody). The standard is not written down.
static func with(rules: Dictionary, where: String, value: Variant) -> Dictionary:
	var out := rules.duplicate()
	var s := split(where)
	if s.is_empty():
		return out
	var rule := find(s[0], s[1])
	var v: Variant = checked(rule, value)
	if v == null:
		return out
	if standard(rule, v):
		out.erase(where)
	else:
		out[where] = v
	return out


## Only what there is, only values that can be (a settings file, a server's answer).
static func cleaned(from: Variant) -> Dictionary:
	var out := {}
	if from is Dictionary:
		for k: Variant in from:
			out = with(out, str(k), from[k])
	return out


## What was chosen for one mode: {key: value}.
static func only(rules: Dictionary, mode: int) -> Dictionary:
	var out := {}
	for r: Dictionary in of(mode):
		var where := path(mode, r["key"])
		if rules.has(where):
			out[r["key"]] = rules[where]
	return out


static func without(rules: Dictionary, mode: int) -> Dictionary:
	var out := rules.duplicate()
	for r: Dictionary in of(mode):
		out.erase(path(mode, r["key"]))
	return out


## A value in words: "8 min", "automatic", "on".
static func show(rule: Dictionary, value: Variant) -> String:
	match int(rule["kind"]):
		SWITCH:
			return "on" if bool(value) else "off"
		CHOICE:
			return str(rule["names"][clampi(int(value), 0, (rule["names"] as Array).size() - 1)])
	if str(rule["zero"]) != "" and is_zero_approx(float(value)):
		return str(rule["zero"])
	return (str(roundi(value)) if is_equal_approx(float(value), roundf(value)) else "%.1f" % float(value)) + str(rule["unit"])


## Everything that is not the standard, in words (for the countdown and the chat).
static func told(mode: int, now: Dictionary) -> PackedStringArray:
	var out := PackedStringArray()
	for r: Dictionary in of(mode):
		if now.has(r["key"]):
			var text := str(r["text"])
			match int(r["kind"]):
				SWITCH:
					out.append(text if bool(now[r["key"]]) else text + ": no")
				_:
					out.append("%s: %s" % [text, show(r, now[r["key"]])])
	return out


## /rule in the chat: which rule somebody means ("health", "kills to win"), {} = none.
static func meant(mode: int, word: String) -> Dictionary:
	word = word.strip_edges().to_lower()
	var r := find(mode, word)
	if not r.is_empty() or word.is_empty():
		return r
	for q: Dictionary in of(mode):
		if str(q["key"]).begins_with(word) or str(q["text"]).to_lower().contains(word):
			return q
	return {}


## ...and what they want it to be: a number, on/off, or a name ("sniper"). null = not clear.
static func wanted(rule: Dictionary, word: String) -> Variant:
	word = word.strip_edges().to_lower()
	if word in ["standard", "default", "normal"] and not (rule["kind"] == CHOICE and word == "normal"):
		return rule["std"]
	match int(rule["kind"]):
		SWITCH:
			return true if word in ["on", "yes", "1", "true"] else (false if word in ["off", "no", "0", "false"] else null)
		CHOICE:
			for i in (rule["names"] as Array).size():
				if not word.is_empty() and str(rule["names"][i]).to_lower().contains(word):
					return i
			return null
	return float(word) if word.is_valid_float() else null
