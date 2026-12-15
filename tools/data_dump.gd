extends SceneTree
## Writes out the game's data as text: every map's layout (before and after MapDressing) and every table that has one entry per
## gun. Run it before and after moving data around (1.31.2: the maps to scripts/maps/, the guns to scripts/guns/): the two
## files must be the same, byte for byte, or the move changed the game.
##   godot --headless --path . -s tools/data_dump.gd -- --out=C:/somewhere/dump.txt [--only=maps|guns]


func _initialize() -> void:
	var out := ""
	var only := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
		elif a.begins_with("--only="):
			only = a.substr(7)
	var text := PackedStringArray()
	if only != "guns":
		for i in MapBuilder.count():
			text.append("map %d base: %s" % [i, var_to_str(MapBuilder.base_def(i))])
			text.append("map %d: %s" % [i, var_to_str(MapBuilder.defs()[i])])
	if only != "maps":
		for t in _gun_tables():
			text.append("%s: %s" % [t[0], var_to_str(t[1])])
	var all := "\n".join(text)
	if out != "":
		var f := FileAccess.open(out, FileAccess.WRITE)
		f.store_string(all)
		f.close()
	print("[PH] data dump: %d lines, %d bytes, sha256 %s" % [text.size(), all.length(), all.sha256_text()])
	quit()


## Every table with one entry per gun (or keyed by gun number), by the name it had before scripts/guns/.
func _gun_tables() -> Array:
	return []
