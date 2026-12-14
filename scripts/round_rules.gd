class_name RoundRules
extends RefCounted
## Sums behind two rules of 1.27.0, kept apart from the game so tools/rules_check.gd can check them.

const MOST := 20 # rounds in a match


## How many rounds this match should have so that everybody hunts equally often: the length nearest to what the
## host set (`wanted`; the longer one when two are as near) at which all turns come out level. `turns` = hunter
## turns so far of everyone here, `per_round` = hunters a round, `done` = rounds already played. When it cannot be
## level without becoming far longer or shorter (13 players, 4 hunters), the host's number stays.
static func even_rounds(turns: Array, per_round: int, done: int, wanted: int) -> int:
	var n := turns.size()
	if n < 2 or per_round <= 0 or per_round >= n:
		return maxi(wanted, done + 1)
	var t := turns.duplicate()
	var best := -1
	var lo := maxi(done + 1, ceili(wanted * 0.6))
	var hi := mini(MOST, maxi(floori(wanted * 1.7), done + 1))
	for r in range(done + 1, hi + 1):
		t.sort() # whoever hunted least is next, as in start_round
		for i in per_round:
			t[i] = int(t[i]) + 1
		if r < lo or t.min() != t.max():
			continue
		if best < 0 or absi(r - wanted) <= absi(best - wanted):
			best = r
	return best if best > 0 else maxi(wanted, done + 1)


## Who hunts in the next round. `who` = [[id, turns as hunter so far, lot, touched anything since the last round began], ...].
## Whoever hunted least is next and the lot decides between equals; somebody who seems to be gone is only taken when
## there is nobody else.
static func pick_hunters(who: Array, count: int) -> Array:
	var order := who.duplicate()
	order.sort_custom(func(a: Array, b: Array) -> bool:
		if a[3] != b[3]:
			return a[3]
		if a[1] != b[1]:
			return a[1] < b[1]
		return a[2] < b[2])
	return order.slice(0, count).map(func(w: Array) -> int: return w[0])


## The lot for pick_hunters, lowest first. Whoever hunted in the last round draws after the others, so nobody does it twice
## in a row while somebody else is due. A late comer draws last: who was told "you hunt next" still does.
static func lot(hunted_last: bool, late: bool) -> float:
	return randf() + (2.0 if late else 1.0 if hunted_last else 0.0)


## Where a lone hunter may come back (game._far_from): the spawn centres, the furthest from the prop that is left first.
static func far_spawns(pairs: Array, from: Vector3) -> Array[Vector3]:
	var out: Array[Vector3] = []
	for pair: Array in pairs:
		for c: Vector3 in pair.slice(0, 2):
			out.append(c)
	out.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.distance_to(from) > b.distance_to(from))
	return out
