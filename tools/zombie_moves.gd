extends SceneTree
## The zombies' clips into the game (1.33.0): the JSON that the clip baker writes (outside the repo, next to the Tripo takes)
## becomes assets/zombies/moves.res (ZombieMoves).
##   godot --headless --path . -s tools/zombie_moves.gd -- --in=C:/.../clips.json


func _initialize() -> void:
	var src := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--in="):
			src = a.trim_prefix("--in=")
	var text := FileAccess.get_file_as_string(src)
	var d: Dictionary = JSON.parse_string(text) if text != "" else {}
	if d.is_empty():
		print("[PH] zombie moves: FAIL, nothing read from %s" % src)
		quit(1)
		return
	var m := ZombieMoves.new()
	m.fps = float(d["fps"])
	for name: String in d["clips"]:
		var c: Dictionary = d["clips"][name]
		var n := int(c["frames"])
		m.names.append(name)
		m.loops.append(1 if c["loop"] else 0)
		m.frames.append(n)
		m.ground.append(float(c.get("ground", c.get("speed", 0.0))) if c["loop"] else 0.0)
		var mv: Array = c.get("move", [0.0, 0.0, 0.0])
		m.travel.append(Vector3(mv[0], mv[1], mv[2]))
		m.rot.append(PackedFloat32Array(c["rot"]))
		var p: Array = c["pos"]
		var hips := PackedVector3Array()
		for f in n:
			hips.append(Vector3(p[f * 3], p[f * 3 + 1], p[f * 3 + 2]))
		m.pos.append(hips)
		if (c["rot"] as Array).size() != n * ZombieMoves.BONES * 4:
			print("[PH] zombie moves: FAIL, %s has %d numbers for %d frames" % [name, (c["rot"] as Array).size(), n])
			quit(1)
			return
	for name: String in d["models"]:
		m.model_names.append(name)
		m.model_k.append(PackedFloat32Array(d["models"][name]["k"]))
	var err := ResourceSaver.save(m, ZombieMoves.FILE, ResourceSaver.FLAG_COMPRESS)
	print("[PH] zombie moves: %d clips, %d models -> %s (%s)" % [m.names.size(), m.model_names.size(), ZombieMoves.FILE, error_string(err)])
	quit(0 if err == OK else 1)
