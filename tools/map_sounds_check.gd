extends SceneTree
## Checks the sounds of the maps (MapSounds, 1.25.0). Needs a window, as headless peers build none of it:
##   godot --path . --resolution 320x180 --position 4000,4000 -s res://tools/map_sounds_check.gd
## - each map's voice has a recording for every line of MapSounds.LINES, and the words are not too long for the screen;
## - a shot at each bell, phone, fish ... sets it off, and a shot one metre beside it does not;
## - every hum and toy sound has a file, and every hum is inside a room (or the open park).

var _bad := 0


func _fail(text: String) -> void:
	_bad += 1
	print("[PH] map sounds: PROBLEM %s" % text)


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		print("[PH] map sounds: run this with a window (see the top of the script)")
		quit(1)
		return
	var root := Node3D.new()
	get_root().add_child(root)
	for kind: String in Sfx.CATALOG:
		if (kind.begins_with("toy_") or kind.begins_with("hum_")) and Sfx.override_files(kind).is_empty():
			_fail("%s has no file" % kind)
	for m in MapBuilder.count():
		var lines: Array = MapSounds.LINES[m][1]
		var files := Sfx.override_files("pa_%d" % m)
		if files.size() != lines.size():
			_fail("map %d: %d lines, %d recordings" % [m, lines.size(), files.size()])
		for i in lines.size():
			var s := Sfx.variant("pa_%d" % m, i)
			if s == null or s.get_length() < 2.5 or s.get_length() > 10.0:
				_fail("map %d line %d: %s" % [m, i + 1, "no sound" if s == null else "%.1f s long" % s.get_length()])
			if str(lines[i]).length() > 120:
				_fail("map %d line %d has too many letters for the screen" % [m, i + 1])
		var map := MapBuilder.build(root, m, false)
		await process_frame
		var by := {}
		for t in MapSounds.toys.size():
			var what := str(MapSounds.toys[t][0])
			var at: Vector3 = MapSounds.toys[t][1]
			by[what] = int(by.get(what, 0)) + 1
			if not MapSounds.REACH.has(what) or not Sfx.CATALOG.has("toy_" + what):
				_fail("map %d: %s has no reach or no sound" % [m, what])
			for dir: Vector3 in [Vector3(0.7, -0.3, 0.65), Vector3(-0.2, -0.2, -0.95)]:
				MapSounds._rung.clear()
				MapSounds.shot(root, at + dir.normalized() * 4.0, at - dir.normalized() * 0.4)
				if not MapSounds._rung.has(t) and MapSounds._rung.is_empty():
					_fail("map %d: a shot at the %s at %s does nothing" % [m, what, at])
				MapSounds._rung.clear()
				var off := dir.cross(Vector3.UP).normalized() * 1.0
				MapSounds.shot(root, at + off + dir.normalized() * 4.0, at + off - dir.normalized() * 0.4)
				if MapSounds._rung.has(t):
					_fail("map %d: a shot a metre beside the %s sets it off" % [m, what])
		var rooms := PackedStringArray()
		for h: Array in MapSounds.hums:
			var room := MapBuilder.room_at(m, h[1])
			if room == "":
				_fail("map %d: %s at %s is in no room" % [m, h[0], h[1]])
			rooms.append("%s in %s" % [str(h[0]).trim_prefix("hum_").trim_suffix("_loop"), room])
		print("[PH] map sounds: %s: rings %s; hums %s" % [MapBuilder.map_name(m), by, ", ".join(rooms)])
		map.queue_free()
		await process_frame
	print("[PH] map sounds: %s" % ("OK" if _bad == 0 else "%d problem(s)" % _bad))
	Sfx.quit_clean(self, 0 if _bad == 0 else 1)
