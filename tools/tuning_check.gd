extends SceneTree
## Checks the 1.17.0 tuning stays coherent (smoke X): the grenade falloff and miss penalty, and the
## taunt wheel's sizes (each bigger taunt scores more, is louder and longer, and is seen longer).
##   godot --headless --path . -s tools/tuning_check.gd
## Prints "[PH] tuning check: OK (N cases)" or one "[PH] tuning check: FAIL ..." line per problem.

var _cases := 0
var _fails := 0


func _initialize() -> void:
	# Grenade: 50 within 0.5 m, then linear to 0 at 4 m.
	for row: Array in [[0.0, 50], [0.5, 50], [1.0, 43], [2.0, 29], [3.0, 14], [3.99, 0], [4.0, 0], [6.0, 0]]:
		_expect(PH.grenade_damage(row[0]) == row[1], "grenade at %.2f m: want %d, got %d" % [row[0], row[1],
			PH.grenade_damage(row[0])])
	var last := 1000
	for i in 41:
		var d := PH.grenade_damage(i * 0.1)
		_expect(d <= last, "grenade damage rises again at %.1f m" % (i * 0.1))
		last = d
	_expect(PH.GRENADE_DECOY_PENALTY == 20, "grenade miss penalty: want 20, got %d" % PH.GRENADE_DECOY_PENALTY)
	# The smallest props: a near-direct grenade finishes them, the median prop survives any grenade.
	var hp: Array = []
	for id in PropLibrary.count():
		hp.append(PH.prop_max_health(id))
	hp.sort()
	_expect(PH.grenade_damage(0.0) >= int(hp[0]), "a direct grenade no longer finishes the smallest prop (%d hp)" % hp[0])
	_expect(PH.grenade_damage(0.0) < int(hp[hp.size() / 2]), "a grenade one-shots the median prop (%d hp)" % hp[hp.size() / 2])

	# Taunt wheel: 3 sizes, scoring 1/2/3; each bigger one louder, longer, seen longer, and not a worse
	# rate of points than the one below (or nobody would pick it).
	_expect(PH.TAUNT_TIERS.size() == 3, "want 3 taunt sizes, got %d" % PH.TAUNT_TIERS.size())
	for i in PH.TAUNT_TIERS.size():
		var t: Dictionary = PH.TAUNT_TIERS[i]
		_expect(int(t["points"]) == i + 1, "%s taunt scores %d, want %d" % [t["name"], t["points"], i + 1])
		_expect(int(t["sounds"]) >= 1 and int(t["sounds"]) <= PH.TAUNT_KINDS, "%s taunt sound count" % t["name"])
		if i > 0:
			var lo: Dictionary = PH.TAUNT_TIERS[i - 1]
			for key in ["db", "sounds", "marker", "cooldown"]:
				_expect(float(t[key]) > float(lo[key]), "%s taunt: %s must be more than %s's" % [t["name"], key, lo["name"]])
			_expect(float(t["points"]) / float(t["cooldown"]) >= float(lo["points"]) / float(lo["cooldown"]),
				"%s taunt scores slower than %s" % [t["name"], lo["name"]])
	_expect(float(PH.TAUNT_TIERS[0]["cooldown"]) == PH.TAUNT_COOLDOWN, "a small taunt keeps the old cooldown")
	_expect(PH.AUTO_TAUNT_INTERVAL == 45.0, "the auto-taunt stays at 45 s")

	if _fails == 0:
		print("[PH] tuning check: OK (%d cases)" % _cases)
	quit(1 if _fails > 0 else 0)


func _expect(ok: bool, what: String) -> void:
	_cases += 1
	if not ok:
		_fails += 1
		print("[PH] tuning check: FAIL %s" % what)
