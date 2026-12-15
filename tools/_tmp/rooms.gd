extends SceneTree
func _init() -> void:
	for i in MapBuilder.count():
		var d: Dictionary = MapBuilder.defs()[i]
		print("MAP ", i, " ", d["name"], " half ", d["half"], " pairs ", MapBuilder.spawn_pairs(i))
		for r in d.get("room_names", []):
			print("   ", r[1], " ", r[0], " y ", r[2], "..", r[3])
		print("   keys ", d.keys())
	quit()
