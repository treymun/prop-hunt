extends SceneTree
## Runs a tool that needs the game's autoloads (Net, Settings, Sfx...): -s scripts are compiled before those exist, so this
## one names nothing of the game and loads the tool (a Node script) a frame later, once they do:
##   godot --path . -s tools/run_tool.gd -- --tool=res://tools/streak_reel.gd [the tool's own arguments]

var _started := false


func _process(_delta: float) -> bool:
	if _started:
		return false
	_started = true
	var path := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--tool="):
			path = a.substr(7)
	var s := load(path) as GDScript
	if s == null:
		push_error("run_tool: could not load %s" % path)
		quit(1)
		return true
	var n: Node = s.new()
	n.name = "Tool"
	get_root().add_child(n)
	return false
