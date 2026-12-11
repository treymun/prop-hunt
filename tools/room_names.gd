extends SceneTree
## Checks every map's room names: one name may cover several rects only when they form one connected
## area (an L- or U-shaped room); two separate areas with the same name fail (the HUD's "Room:" line
## and the hunters' callouts would be ambiguous).
##   godot --headless --path . -s tools/room_names.gd
## Prints "[PH] room names: OK (N maps)" or one "[PH] room names: DUPLICATE ..." line per problem.


func _initialize() -> void:
	var problems := 0
	var defs: Array = MapBuilder.defs()
	for map_id in defs.size():
		var by_name := {}
		for r in (defs[map_id] as Dictionary).get("room_names", []):
			var n := str(r[1])
			if not by_name.has(n):
				by_name[n] = []
			by_name[n].append(r)
		for n in by_name:
			var rs: Array = by_name[n]
			if rs.size() < 2:
				continue
			# Flood fill over rects that touch (0.05 m tolerance) on overlapping height bands.
			var seen := {}
			var areas := 0
			for start in rs.size():
				if seen.has(start):
					continue
				areas += 1
				seen[start] = true
				var stack := [start]
				while not stack.is_empty():
					var i: int = stack.pop_back()
					for j in rs.size():
						if not seen.has(j) and _touch(rs[i], rs[j]):
							seen[j] = true
							stack.append(j)
			if areas > 1:
				problems += 1
				print("[PH] room names: DUPLICATE \"%s\" on %s (%d separate areas)" % [n,
					MapBuilder.map_name(map_id), areas])
	if problems == 0:
		print("[PH] room names: OK (%d maps)" % defs.size())
	quit(1 if problems > 0 else 0)


func _touch(a: Array, b: Array) -> bool:
	var ra: Rect2 = a[0]
	var rb: Rect2 = b[0]
	if float(a[3]) < float(b[2]) or float(b[3]) < float(a[2]):
		return false # different floors
	return ra.grow(0.05).intersects(rb.grow(0.05))
