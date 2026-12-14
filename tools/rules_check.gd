extends SceneTree
## The sums behind the rules of RoundRules: does everybody really hunt equally often, for 2 to 16 players, and is
## somebody who walked away the last one to be chosen (1.29.0)?
##   godot --headless --path . -s tools/rules_check.gd

func _initialize() -> void:
	var bad := 0
	for n in range(2, 17):
		for ratio: int in [3, 4]:
			var per := clampi(roundi(float(n) / ratio), 1, n - 1)
			var turns: Array = []
			turns.resize(n)
			turns.fill(0)
			var want := 6
			var r := RoundRules.even_rounds(turns, per, 0, want)
			var level := r * per % n == 0
			# asking again before every round must not move the goal
			var t := turns.duplicate()
			var moved := false
			for done in r:
				if RoundRules.even_rounds(t, per, done, want) != r:
					moved = true
				t.sort()
				for i in per:
					t[i] += 1
			if n % 2 == 0 and ratio == 3 or moved or not level:
				print("[PH] %2d players, %d hunters: %d rounds (set to %d)%s%s" % [n, per, r, want, "" if level else ", turns not level", ", MOVED" if moved else ""])
			if moved or (not level and r != want) or (n <= 6 and not level) or r < 1 or r > RoundRules.MOST:
				bad += 1
	# someone joins after three rounds of four players (they start level with the fewest turns)
	var late := RoundRules.even_rounds([1, 1, 1, 0, 0], 1, 3, 6)
	print("[PH] a fifth player after round 3: %d rounds" % late)
	if late < 4 or late > 10:
		bad += 1
	if RoundRules.even_rounds([0, 0, 0], 1, 5, 2) < 6: # never shorter than what was played
		bad += 1
	var far := RoundRules.far_spawns([[Vector3(0, 0, 0), Vector3(9, 0, 0)], [Vector3(-20, 0, 0), Vector3(4, 0, 0)]], Vector3(8, 0, 0))[0]
	if far != Vector3(-20, 0, 0):
		bad += 1
	bad += _hunters_check()
	print("[PH] rules check: %s" % ("OK" if bad == 0 else "FAIL (%d)" % bad))
	quit(0 if bad == 0 else 1)


## Who hunts next: nobody is ever two turns ahead of anybody else, nobody hunts twice in a row, and who touched nothing is
## only taken when there are not enough others.
func _hunters_check() -> int:
	var bad := 0
	for n in range(2, 17):
		var per := clampi(roundi(n / 3.0), 1, n - 1)
		var turns: Array = []
		turns.resize(n)
		turns.fill(0)
		var last: Array = []
		for r in 40:
			var who := []
			for i in n:
				who.append([i + 1, turns[i], RoundRules.lot(i + 1 in last, false), true])
			var got := RoundRules.pick_hunters(who, per)
			if got.size() != per:
				bad += 1
			for id: int in got:
				turns[id - 1] += 1
				if id in last:
					bad += 1
			last = got
			if turns.max() - turns.min() > 1:
				bad += 1
	if RoundRules.pick_hunters([[7, 0, 0.1, false], [8, 3, 0.9, true], [9, 3, 0.2, true]], 1) != [9]: # (7 has hunted least, but is not there)
		bad += 1
	if RoundRules.pick_hunters([[7, 0, 0.1, false], [8, 3, 0.9, true], [9, 3, 0.2, true]], 3) != [9, 8, 7]:
		bad += 1
	if bad > 0:
		print("[PH] who hunts next: %d mistakes" % bad)
	return bad
