extends SceneTree
## Prop-hunt camouflage audit of every map, from the real built map:
##  - look-alikes: for each fake prop (group "decoy"), is there another of the same type within
##    LOOK_R metres? A prop that disguises as a type with no twin nearby stands out as "the odd one";
##  - singles: prop types that have no twin within LOOK_R anywhere on the map;
##  - per named room: decoys, decoys per 10 m2 (gross room area), share with a twin nearby.
##   godot --headless --path . -s tools/lookalike_audit.gd -- [--maps=0,4] [--r=8] [--rooms]
## Prints one summary line per map: "[PH] lookalike: <map>: N decoys, X% with a twin within R m,
## K single types". Rooms are printed with --rooms (thin rooms first).

var look_r := 8.0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else ""
	look_r = float(args.get("r", look_r))
	var maps: Array = []
	for s in str(args.get("maps", "0,1,2,3,4,5")).split(","):
		maps.append(int(s))
	for m: int in maps:
		var holder := Node3D.new()
		get_root().add_child(holder)
		MapBuilder.build(holder, m)
		await process_frame
		_audit(m, args.has("rooms"))
		holder.free()
		await process_frame
	quit()


func _audit(m: int, rooms: bool) -> void:
	var decoys: Array = []
	for d in get_root().get_tree().get_nodes_in_group("decoy"):
		if d.is_queued_for_deletion() or not d.has_meta("prop_id") or d.is_in_group("clone"):
			continue
		decoys.append([int(d.get_meta("prop_id")), (d as Node3D).global_position])
	var twin := 0
	var single_types := {}
	var per_room := {}
	for i in decoys.size():
		var id: int = decoys[i][0]
		var p: Vector3 = decoys[i][1]
		var has := false
		for j in decoys.size():
			if i != j and decoys[j][0] == id and (decoys[j][1] as Vector3).distance_to(p) <= look_r:
				has = true
				break
		if has:
			twin += 1
		else:
			single_types[id] = int(single_types.get(id, 0)) + 1
		var room := MapBuilder.room_at(m, p)
		if not per_room.has(room):
			per_room[room] = [0, 0]
		per_room[room][0] += 1
		per_room[room][1] += 1 if has else 0
	# Types where no copy at all has a twin nearby.
	var lonely := PackedStringArray()
	for id in single_types:
		var total := 0
		for d in decoys:
			if d[0] == id:
				total += 1
		if int(single_types[id]) == total:
			lonely.append("%s x%d" % [PropLibrary.prop_name(id), total])
	var pct := 100.0 * twin / maxf(decoys.size(), 1)
	print("[PH] lookalike: %s: %d decoys, %.0f%% with a twin within %.0f m, %d single types: %s" % [
		MapBuilder.map_name(m), decoys.size(), pct, look_r, lonely.size(), ", ".join(lonely)])
	if not rooms:
		return
	var areas := {}
	for r in (MapBuilder.defs()[m] as Dictionary).get("room_names", []):
		var rect: Rect2 = r[0]
		areas[str(r[1])] = float(areas.get(str(r[1]), 0.0)) + rect.get_area()
	var rows: Array = []
	for room in per_room:
		var a := float(areas.get(room, 0.0))
		var dens: float = 10.0 * per_room[room][0] / a if a > 0.0 else -1.0
		rows.append([dens, room, per_room[room][0], per_room[room][1], a])
	for room in areas:
		if not per_room.has(room):
			rows.append([0.0, room, 0, 0, areas[room]])
	rows.sort_custom(func(x: Array, y: Array) -> bool: return x[0] < y[0])
	for r in rows:
		print("[PH]   room %-22s %4d decoys %6.0f m2  %5.2f /10m2  twins %3.0f%%" % [r[1], r[2], r[4], r[0],
			100.0 * r[3] / maxf(r[2], 1)])
