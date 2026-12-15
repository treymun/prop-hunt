extends SceneTree
func _initialize() -> void:
	for r: Array in MapBuilder._def(2)["room_names"]:
		print("[PH] room ", r[1], " ", r.slice(2))
	quit()
