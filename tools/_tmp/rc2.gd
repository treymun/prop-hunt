extends SceneTree
func _init() -> void:
	var d: Dictionary = MapBuilder.defs()[5]
	for t in d["tints"]:
		if maxf(absf((t[0] as Rect2).get_center().x), absf((t[0] as Rect2).get_center().y)) > 20.0: print("tint ", t)
	for b in d["blocks"]:
		var r: Vector4 = b["r"]
		if float(b["h"]) > 1.1 and not (absf(r.x) < 4 and absf(r.y) < 3):
			print("block x %.2f..%.2f z %.2f..%.2f h %.2f y %s %s" % [r.x - r.z / 2, r.x + r.z / 2, r.y - r.w / 2, r.y + r.w / 2, b["h"], b.get("y", 0.0), b.get("mat", b.get("c", ""))])
	quit()
