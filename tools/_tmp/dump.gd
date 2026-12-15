extends SceneTree
func _init() -> void:
	for id in 6:
		var d: Dictionary = MapBuilder._def(id)
		print("== ", id, " open_windows ", d.get("open_windows", false), " openings ", d.get("boundary_openings", []).size(), " half ", d["half"])
		var rn := ""
		for r in d.get("room_names", []): rn += "%s %s | " % [r[1], (r[0] as Rect2)]
		print("  rooms ", rn)
		var kinds := {}
		for w in d.get("windows", []):
			var k := str(w[3]) if w.size() > 3 else "-"
			kinds[k] = int(kinds.get(k, 0)) + 1
		print("  windows ", kinds)
		var boxes := MapBuilder._solid_boxes(d)
		for s in d.get("signs", []):
			if MapBuilder._sign_stands_free(d, boxes, s[0], float(s[1])):
				var p: Vector3 = s[0]
				var up := ""; var dn := ""
				for q in d.get("wall_panels", []):
					var o: Vector3 = q[0] - p; var h: Vector3 = q[1].abs() * 0.5
					if absf(o.x) - h.x < 0.15 + (0.0 if int(s[1]) % 180 == 90 else float(s[3]) * 0.5) and absf(o.z) - h.z < 0.15 + (float(s[3]) * 0.5 if int(s[1]) % 180 == 90 else 0.0):
						if o.y + h.y > 0.3 and o.y - h.y < 0.5 and o.y > 0: up += str(q[1].snapped(Vector3.ONE * 0.01))
						elif o.y - h.y < -0.3 and o.y + h.y > -0.5 and o.y < 0: dn += str(q[1].snapped(Vector3.ONE * 0.01))
				print("  free ", p, " '", s[2], "' up:", up.left(70), " down:", dn.left(70))
	quit()
