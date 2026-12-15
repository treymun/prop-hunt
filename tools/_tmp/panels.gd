extends SceneTree
func _init() -> void:
	for m in 6:
		var d: Dictionary = MapBuilder.defs()[m]
		var cov := MapBoards.covered(d, m)
		var ps: Array = d.get("wall_panels", [])
		print("MAP %d: %d panels, covered %d" % [m, ps.size(), cov.size()])
		for i in ps.size():
			var c: Vector3 = ps[i][0]; var s: Vector3 = ps[i][1]
			var ax := 0 if s.x < 0.09 else (2 if s.z < 0.09 else -1)
			if ax < 0 or s.y < 0.28 or s.y > 2.2 or cov.has(i): continue
			var al := 2 - ax
			if s[al] < 0.28 or s[al] > 3.4 or c.y - s.y * 0.5 < 0.6: continue
			# in front of it / behind it
			var front := 0; var back := 0
			for j in ps.size():
				if j == i: continue
				var o: Vector3 = ps[j][0] - c; var q: Vector3 = ps[j][1]
				if absf(o[ax]) < 0.08 and absf(o.y) < (s.y + q.y) * 0.5 - 0.02 and absf(o[al]) < (s[al] + q[al]) * 0.5 - 0.02 and q[ax] < 0.12:
					if q.y * q[al] < s.y * s[al]: front += 1
					else: back += 1
			var board := false
			for b: Array in MapBoards.BOARDS.get(m, []):
				if (b[0] as Vector3).distance_to(c) < 0.15: board = true
			if board or front > 1: continue
			print("%d|%s|%.2f,%.2f,%.2f|%s %.2fx%.2f|%s|%s|front %d back %d" % [i, MapBuilder.room_at(m, c + Vector3(0, 0, 0)), c.x, c.y, c.z, "z" if ax == 0 else "x", s[al], s.y, (ps[i][2] as Color).to_html(false), str(ps[i].slice(3)), front, back])
	quit()
