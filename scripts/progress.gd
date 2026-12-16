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
const XP_FIGHT_MOST := 400 # (most a match of kills, assists and the game's own work gives, before playing and winning; 1.32.0: was 300)
const XP_WAVES_MOST := 700 # Zombies (1.32.0): waves and kills; it stopped at wave 20 before
const XP_BOMB_ROUND := 8 # (1.32.0) the game's own work: each Bomb round played...
const XP_PLANT := 15
const XP_DEFUSE := 20
const XP_HELD := 1 # ...each 4 s in the room in Hold the Room
const XP_ZOMBIE := 1 # each zombie, and a revive is worth 10

const HATS := ["No hat", "Party hat", "Traffic cone", "Cowboy hat", "Chef's hat", "Propeller cap", "Viking helmet",
	"Top hat", "Wizard hat", "Crown", "Halo", "Pirate hat", "Samurai helmet", "Jester hat", "Graduation cap", "Laurel wreath",
	"Centurion helmet", "Devil horns", "Inferno crown"]
const PAINTS := ["Factory", "Snow", "Jungle", "Candy", "Tiger", "Carbon", "Neon", "Gold", "Damascus", "Marble", "Frostbite",
	"Dragon scale", "Hologram", "Aurora", "Thunderstorm", "Diamond"]
## The first is a different one each time, the next six everybody has.
const TAUNTS := ["Surprise me", "Jingle", "Boing", "Duck", "Air horn", "Wolf whistle", "Ba-dum-tss",
	"Rubber chicken", "Cuckoo clock", "Sad trombone", "Evil laugh", "Kazoo", "Slide whistle", "Screaming goat", "Gong",
	"Grumpy cat", "Banjo"]
## The puff when a prop changes what it is (1.32.0): the same size and time for all of them, only the look differs.
const PUFFS := ["Dust", "Confetti", "Sparks", "Autumn leaves", "Snowflakes", "Bubbles", "Glitter"]
## [level, "hat" / "paint" / "taunt", which]
const UNLOCKS := [
	[2, "hat", 1], [3, "taunt", 7], [4, "paint", 1], [5, "hat", 2], [6, "paint", 2], [7, "hat", 3], [8, "taunt", 8],
	[9, "hat", 4], [10, "paint", 3], [11, "hat", 5], [12, "taunt", 9], [13, "paint", 4], [14, "hat", 6], [15, "hat", 7],
	[16, "paint", 5], [17, "taunt", 10], [18, "hat", 8], [19, "paint", 6], [20, "hat", 9], [22, "paint", 7], [25, "hat", 10],
	[26, "paint", 8], [27, "hat", 11], [28, "paint", 9], [30, "hat", 12], [31, "paint", 10], [33, "hat", 13], [34, "paint", 11],
	[36, "hat", 14], [37, "paint", 12], [39, "hat", 15], [40, "paint", 13], [42, "hat", 16], [44, "paint", 14], [46, "hat", 17],
	[48, "paint", 15], [50, "hat", 18],
	# 1.32.0: the levels that brought nothing
	[21, "taunt", 11], [23, "puff", 1], [24, "taunt", 12], [29, "taunt", 13], [32, "puff", 2], [35, "taunt", 14], [38, "puff", 3],
	[41, "taunt", 15], [43, "puff", 4], [45, "puff", 5], [47, "taunt", 16], [49, "puff", 6],
]
## The ranks (1.31.0): [from level, name, colour]. LevelBadge draws each its own way.
const RANKS := [[1, "Rookie", Color(0.78, 0.47, 0.24)], [10, "Veteran", Color(0.62, 0.68, 0.76)], [20, "Elite", Color(0.98, 0.74, 0.18)],
	[30, "Master", Color(0.2, 0.78, 0.9)], [40, "Legend", Color(0.68, 0.34, 1.0)], [50, "Mythic", Color(1.0, 0.27, 0.22)]]

static var xp := 0
static var hat := 0
static var paint := 0
static var taunt := 0
static var puff := 0
static var records := {} # (1.32.0) "wins", "finds", "snipe" (m), "wave/MAP/LEVEL" (the best Zombies wave there)
static var _loaded := false


static func names(kind: String) -> Array:
	return HATS if kind == "hat" else (PAINTS if kind == "paint" else (PUFFS if kind == "puff" else TAUNTS))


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
		puff = int(cfg.get_value("wear", "puff", 0))
		records = cfg.get_value("career", "records", {})
	if _arg("xp") != "": # test hooks: --xp=N, --wear=HAT,PAINT,TAUNT (see `save`)
		xp = int(_arg("xp"))
	if _arg("wear") != "":
		var w := _arg("wear").split(",")
		hat = int(w[0])
		paint = int(w[1]) if w.size() > 1 else 0
		taunt = int(w[2]) if w.size() > 2 else 0
	for kind: String in ["hat", "paint", "taunt", "puff"]:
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
	cfg.set_value("wear", "puff", puff)
	cfg.set_value("career", "records", records)
	cfg.save(PATH)


## A round or a match is over (game._record): add it to the records.
static func note(rec: Dictionary) -> void:
	if bool(rec.get("won", false)):
		records["wins"] = int(records.get("wins", 0)) + 1
	records["finds"] = int(records.get("finds", 0)) + maxi(int(rec.get("finds", 0)), 0)
	records["snipe"] = maxi(int(records.get("snipe", 0)), int(rec.get("snipe", 0)))
	if int(rec.get("wave", 0)) > 0:
		var key := "wave/%d/%d" % [int(rec.get("map", 0)), int(rec.get("level", 0))]
		records[key] = maxi(int(records.get(key, 0)), int(rec["wave"]))


## The records in a line or two, for the Locker.
## `map_name` and `levels` come from the Locker (MapBuilder.map_name, MatchRules.LEVELS): named here, the check tools could not
## load this file.
static func record_lines(map_name: Callable, levels: Array) -> String:
	var out := PackedStringArray(["%s won" % _many(int(records.get("wins", 0)), "round"),
		"%s found or taken out" % _many(int(records.get("finds", 0)), "prop and player").replace("prop and players", "props and players"),
		"longest Last Stand snipe %d m" % int(records.get("snipe", 0))])
	var waves := PackedStringArray()
	for k: String in records:
		if k.begins_with("wave/"):
			var p := k.split("/")
			waves.append("%s %d%s" % [str(map_name.call(int(p[1]))), int(records[k]), "" if int(p[2]) == 1 else " (%s)" % levels[clampi(int(p[2]), 0, levels.size() - 1)]])
	waves.sort()
	return "  ·  ".join(out) + ("\nBest Zombies rounds: " + ", ".join(waves) if not waves.is_empty() else "")


static func _many(n: int, word: String) -> String:
	return "%d %s%s" % [n, word, "" if n == 1 else "s"]


static func chosen(kind: String) -> int:
	return hat if kind == "hat" else (paint if kind == "paint" else (puff if kind == "puff" else taunt))


static func choose(kind: String, i: int) -> void:
	match kind:
		"hat":
			hat = i
		"paint":
			paint = i
		"taunt":
			taunt = i
		"puff":
			puff = i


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
static func fight_worth(kills: int, assists: int, work := 0) -> int:
	return mini(maxi(kills, 0) * XP_KILL + maxi(assists, 0) * XP_ASSIST + maxi(work, 0), XP_FIGHT_MOST)


static func wave_worth(waves: int, work := 0) -> int:
	return mini(maxi(waves, 0) * XP_WAVE + maxi(work, 0), XP_WAVES_MOST)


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
	return "%s: %s" % [{"hat": "Hat", "paint": "Gun paint", "taunt": "Taunt", "puff": "Disguise puff"}[u[1]], names(u[1])[u[2]]]


## The next thing to come, or empty.
static func next() -> Array:
	var best: Array = []
	for u: Array in UNLOCKS: # (not in level order since 1.32.0)
		if u[0] > level() and (best.is_empty() or u[0] < best[0]):
			best = u
	return best


# ------------------------------------------------------------------ over the network

static func pack() -> int:
	return level() + hat * 100 + paint * 10000 + taunt * 1000000 + puff * 100000000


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


## The taunt sounds (from TAUNT_KINDS on) a player of this pack has won in the locker by now (1.32.0, "Surprise me").
static func won_taunts(wear: int) -> Array:
	var lvl := maxi(wear, 0) % 100
	var out: Array = []
	for u: Array in UNLOCKS:
		if u[1] == "taunt" and int(u[0]) <= lvl:
			out.append(int(u[2]) - 1)
	return out


## The favourite taunt sound, or -1 for any.
static func taunt_in(wear: int) -> int:
	return _part(wear, 1000000, TAUNTS.size()) - 1


static func puff_in(wear: int) -> int:
	return _part(wear, 100000000, PUFFS.size())


static func _part(wear: int, unit: int, size: int) -> int:
	var v := (maxi(wear, 0) / unit) % 100
	return v if v < size else 0
