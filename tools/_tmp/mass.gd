extends SceneTree
func _init() -> void:
	var out := []
	for i in PropLibrary.count():
		var s := PropLibrary.size(i)
		out.append([PropFeel.kilos(i), "%s %.1fkg h%.2f %s %s (%.1f %.1f %.1f)" % [PropLibrary.prop_name(i), PropFeel.kilos(i), PropFeel.heft(i), PropFeel.material(i).substr(0,3), PropFeel.move_style(i), s.x, s.y, s.z]])
	out.sort_custom(func(a, b): return a[0] < b[0])
	for o in out: print("L ", o[1])
	quit()
