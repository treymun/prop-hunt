extends SceneTree
func _initialize() -> void:
	var r: Resource = load("res://assets/nav/horde0.res")
	for k: String in ["things"]:
		if r.get_meta(k, null) != null:
			for t: Variant in r.get_meta(k):
				print("[PH] thing ", t)
	if r.get("things") == null:
		print("[PH] props: ", r.get_property_list().map(func(p: Dictionary) -> String: return p["name"]))
	quit()
