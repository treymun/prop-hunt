extends SceneTree
## Writes props.json: for every prop of the game its real size, the matrix that fits its GLB to that size (turned the
## right way: feet on the floor, centred, front = -Z) and the shine the game gives it.
##   godot --headless --path <PropHunt repo> -s <this file> -- --out=<folder>

func _initialize() -> void:
	var out := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
	var all := {}
	for id in PropLibrary.count():
		var path := PropLibrary.model_path(id)
		if not ResourceLoader.exists(path):
			print("no model: ", PropLibrary.prop_name(id))
			continue
		var v := PropLibrary.make_visual(id)
		var model := v.find_children("*", "MeshInstance3D", true, false)[0] as Node
		while model.get_parent().name != "Visual":
			model = model.get_parent()
		var t: Transform3D = PropLibrary._model_fit[id]
		var b := t.basis
		var f: Array = PropLibrary.FINISH.get(PropFeel.material(id), PropLibrary.FINISH["plastic"])
		var s := PropLibrary.size(id)
		all[path.get_file().get_basename()] = {"name": PropLibrary.prop_name(id), "size": [s.x, s.y, s.z], "made_of": PropFeel.material(id),
			"roughness": f[0], "metalness": f[1],
			"fit": [b.x.x, b.x.y, b.x.z, 0, b.y.x, b.y.y, b.y.z, 0, b.z.x, b.z.y, b.z.z, 0, t.origin.x, t.origin.y, t.origin.z, 1]}
		v.free()
	var j := FileAccess.open(out.path_join("props.json"), FileAccess.WRITE)
	j.store_string(JSON.stringify(all, " "))
	j.close()
	print("BAKE props ", all.size())
	quit()
