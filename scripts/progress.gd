class_name Progress
extends RefCounted
## Levels that carry over between matches (1.24.0), and what each level unlocks: hats, gun paint and taunts.
##   The server hands out the experience at the end of every round (game.gd _earned); each PC keeps its own in
##   user://progress.cfg. Looks and sounds only: nothing here makes anybody faster, smaller or harder to find.
##   What a player wears travels as one number (`pack`), player.gd `wear`.
##   Hats: Hats.make. Paint: Weapons.paint. Only append to HATS, PAINTS and TAUNTS: their places are synced.

const PATH := "user://progress.cfg"
const MAX_LEVEL := 50
const XP_PLAYED := 20 # for being in the round
const XP_WON := 20
const XP_POINT := 10 # per point scored in it (prop hunt)
const XP_KILL := 10 # the shooter modes (1.31.0: was 4, and 2 an assist)
const XP_ASSIST := 5
const XP_WAVE := 15 # Zombies: each wave lived through (was 12)
const XP_FIGHT_MOST := 300 # (most a match of kills and assists or of waves gives, before playing and winning)

const HATS := ["No hat", "Party hat", "Traffic cone", "Cowboy hat", "Chef's hat", "Propeller cap", "Viking helmet",
	"Top hat", "Wizard hat", "Crown", "Halo", "Pirate hat", "Samurai helmet", "Jester hat", "Graduation cap", "Laurel wreath",
	"Centurion helmet", "Devil horns", "Inferno crown"]
const PAINTS := ["Factory", "Snow", "Jungle", "Candy", "Tiger", "Carbon", "Neon", "Gold", "Damascus", "Marble", "Frostbite",
	"Dragon scale", "Hologram", "Aurora", "Thunderstorm", "Diamond"]
## The first is a different one each time, the next six everybody has.
const TAUNTS := ["Surprise me", "Jingle", "Boing", "Duck", "Air horn", "Wolf whistle", "Ba-dum-tss",
	"Rubber chicken", "Cuckoo clock", "Sad trombone", "Evil laugh"]
## [level, "hat" / "paint" / "taunt", which]
const UNLOCKS := [
	[2, "hat", 1], [3, "taunt", 7], [4, "paint", 1], [5, "hat", 2], [6, "paint", 2], [7, "hat", 3], [8, "taunt", 8],
	[9, "hat", 4], [10, "paint", 3], [11, "hat", 5], [12, "taunt", 9], [13, "paint", 4], [14, "hat", 6], [15, "hat", 7],
	[16, "paint", 5], [17, "taunt", 10], [18, "hat", 8], [19, "paint", 6], [20, "hat", 9], [22, "paint", 7], [25, "hat", 10],
	[26, "paint", 8], [27, "hat", 11], [28, "paint", 9], [30, "hat", 12], [31, "paint", 10], [33, "hat", 13], [34, "paint", 11],
	[36, "hat", 14], [37, "paint", 12], [39, "hat", 15], [40, "paint", 13], [42, "hat", 16], [44, "paint", 14], [46, "hat", 17],
	[48, "paint", 15], [50, "hat", 18],
]
## The ranks (1.31.0): [from level, name, colour]. LevelBadge draws each its own way.
const RANKS := [[1, "Rookie", Color(0.78, 0.47, 0.24)], [10, "Veteran", Color(0.62, 0.68, 0.76)], [20, "Elite", Color(0.98, 0.74, 0.18)],
	[30, "Master", Color(0.2, 0.78, 0.9)], [40, "Legend", Color(0.68, 0.34, 1.0)], [50, "Mythic", Color(1.0, 0.27, 0.22)]]

static var xp := 0
static var hat := 0
static var paint := 0
static var taunt := 0
static var _loaded := false


static func names(kind: String) -> Array:
	return HATS if kind == "hat" else (PAINTS if kind == "paint" else TAUNTS)


## Bots and servers have no career, and never touch the player's file (they share its folder).
static func active() -> bool:
	if _arg("xp") != "":
		return true
	return DisplayServer.get_name() != "headless" and _arg("bot") + _arg("practice-bot") + _arg("dedicated") == ""


## A start option's value ("yes" without one, "" when it is not there). Not Net.args: the tools load this
## file through PropLibrary, without the autoloads.
static func _arg(key: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a == "--" + key:
			return "yes"
		if a.begins_with("--%s=" % key):
			return a.substr(key.length() + 3)
	return ""


static func ready() -> void:
	if _loaded:
		return
	_loaded = true
	if not active():
		return
	var cfg := ConfigFile.new()
	if cfg.load(PATH) == OK:
		xp = maxi(int(cfg.get_value("career", "xp", 0)), 0)
		hat = int(cfg.get_value("wear", "hat", 0))
		paint = int(cfg.get_value("wear", "paint", 0))
		taunt = int(cfg.get_value("wear", "taunt", 0))
	if _arg("xp") != "": # test hooks: --xp=N, --wear=HAT,PAINT,TAUNT (see `save`)
		xp = int(_arg("xp"))
	if _arg("wear") != "":
		var w := _arg("wear").split(",")
		hat = int(w[0])
		paint = int(w[1]) if w.size() > 1 else 0
		taunt = int(w[2]) if w.size() > 2 else 0
	for kind: String in ["hat", "paint", "taunt"]:
		if not has(kind, chosen(kind)):
			choose(kind, 0)


static func save() -> void:
	if not active() or _arg("name") != "": # (test runs keep nothing, like the settings)
		return
	var cfg := ConfigFile.new()
	cfg.set_value("career", "xp", xp)
	cfg.set_value("wear", "hat", hat)
	cfg.set_value("wear", "paint", paint)
	cfg.set_value("wear", "taunt", taunt)
	cfg.save(PATH)


static func chosen(kind: String) -> int:
	return hat if kind == "hat" else (paint if kind == "paint" else taunt)


static func choose(kind: String, i: int) -> void:
	match kind:
		"hat":
			hat = i
		"paint":
			paint = i
		"taunt":
			taunt = i


## Experience a level takes: 80 for the first, 15 more each time.
static func cost(level: int) -> int:
	return 80 + 15 * (level - 1)


## [level, experience into it]
static func at(total: int) -> Array:
	var level := 1
	while level < MAX_LEVEL and total >= cost(level):
		total -= cost(level)
		level += 1
	return [level, total]


static func level() -> int:
	return at(xp)[0]


## What a shooter match's kills and assists are worth (firefight.gd at its end; XpBar while it runs).
static func fight_worth(kills: int, assists: int) -> int:
	return mini(maxi(kills, 0) * XP_KILL + maxi(assists, 0) * XP_ASSIST, XP_FIGHT_MOST)


static func wave_worth(waves: int) -> int:
	return mini(maxi(waves, 0) * XP_WAVE, XP_FIGHT_MOST)


## Which of RANKS a level is in.
static func rank_of(lv: int) -> int:
	var r := 0
	for i in RANKS.size():
		if lv >= int(RANKS[i][0]):
			r = i
	return r


static func rank_name(lv: int) -> String:
	return str(RANKS[rank_of(lv)][1])


## The level that unlocks a thing (1 = everybody has it).
static func level_of(kind: String, i: int) -> int:
	for u: Array in UNLOCKS:
		if u[1] == kind and u[2] == i:
			return u[0]
	return 1


static func has(kind: String, i: int) -> bool:
	return i >= 0 and i < names(kind).size() and level() >= level_of(kind, i)


## What the levels from `a` (not itself) to `b` unlock.
static func unlocked(a: int, b: int) -> Array:
	return UNLOCKS.filter(func(u: Array) -> bool: return u[0] > a and u[0] <= b)


static func title(u: Array) -> String:
	return "%s: %s" % [{"hat": "Hat", "paint": "Gun paint", "taunt": "Taunt"}[u[1]], names(u[1])[u[2]]]


## The next thing to come, or empty.
static func next() -> Array:
	for u: Array in UNLOCKS:
		if u[0] > level():
			return u
	return []


# ------------------------------------------------------------------ over the network

static func pack() -> int:
	return level() + hat * 100 + paint * 10000 + taunt * 1000000


## Practice bots dress up too (no level: that one is for people).
static func bot_pack(seed_text: String) -> int:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(seed_text)
	return (rng.randi_range(1, HATS.size() - 1) if rng.randf() < 0.7 else 0) * 100 \
		+ (rng.randi_range(1, PAINTS.size() - 1) if rng.randf() < 0.5 else 0) * 10000


static func level_in(wear: int) -> int:
	return clampi(wear % 100, 0, MAX_LEVEL) if wear > 0 else 0


static func hat_in(wear: int) -> int:
	return _part(wear, 100, HATS.size())


static func paint_in(wear: int) -> int:
	return _part(wear, 10000, PAINTS.size())


## The favourite taunt sound, or -1 for any.
static func taunt_in(wear: int) -> int:
	return _part(wear, 1000000, TAUNTS.size()) - 1


static func _part(wear: int, unit: int, size: int) -> int:
	var v := (maxi(wear, 0) / unit) % 100
	return v if v < size else 0
