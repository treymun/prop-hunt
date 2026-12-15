extends SceneTree
func _init() -> void:
	var m := int(OS.get_cmdline_user_args()[0]) if OS.get_cmdline_user_args().size() > 0 else 4
	var d: Dictionary = MapBuilder.defs()[m]
	for key in d.keys():
		if not (d[key] is Array): continue
		var i := -1
		for b in d.get(key, []):
			i += 1
			if not b is Array or b.size() < 2 or not b[0] is Vector3 or not b[1] is Vector3:
				continue
			var p: Vector3 = b[0]
			var s: Vector3 = b[1]
			var thin := minf(s.x, s.z)
			var wide := maxf(s.x, s.z)
			if thin > 0.4 or wide < 0.9 or s.y < 0.55 or p.y > 4.5:
				continue
			var c := "-"
			for e in b:
				if e is Color:
					c = (e as Color).to_html(false)
			print("%s %d  at (%.2f, %.2f, %.2f)  size %.2f x %.2f  thick %.2f  faces %s  %s %s" % [key, i, p.x, p.y, p.z, wide, s.y, thin, "z" if s.x > s.z else "x", c, b.back()])
	for s in d.get("signs", []):
		print("sign ", s)
	for k in ["lamps", "lamp_posts", "trees"]:
		print(k, " ", d.get(k, []))
	quit()
