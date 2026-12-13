extends SceneTree
## The sums behind the 1.27.0 rules (RoundRules): does everybody really hunt equally often, for 2 to 16 players?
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
	var far := RoundRules.far_spawn([[Vector3(0, 0, 0), Vector3(9, 0, 0)], [Vector3(-20, 0, 0), Vector3(4, 0, 0)]], Vector3(8, 0, 0))
	if far != Vector3(-20, 0, 0):
		bad += 1
	print("[PH] rules check: %s" % ("OK" if bad == 0 else "FAIL (%d)" % bad))
	quit(0 if bad == 0 else 1)
