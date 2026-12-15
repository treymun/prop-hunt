extends SceneTree
func _init() -> void:
	for m in 6:
		var d: Dictionary = MapBuilder.defs()[m]
		var n := {}
		for key in ["solids"]:
			for s: Array in d.get(key, []):
				var c: Vector3 = s[0]; var z: Vector3 = s[1]
				if c.y - z.y * 0.5 > 0.4 or z.y < 1.5 or maxf(z.x, z.z) > 4.0: continue
				var k := "%s %s %.2fx%.2fx%.2f %s" % [key, MapBuilder.room_at(m, c), minf(z.x, z.z), maxf(z.x, z.z), z.y, (s[2] as Color).to_html(false)]
				n[k] = int(n.get(k, 0)) + 1
		for b: Dictionary in d.get("blocks", []):
			var r: Vector4 = b["r"]
			if float(b["h"]) < 1.5 or maxf(r.z, r.w) > 4.0 or float(b.get("y", 0.0)) > 0.4: continue
			var k := "blocks %s %.2fx%.2fx%.2f %s" % [MapBuilder.room_at(m, Vector3(r.x, 1, r.y)), minf(r.z, r.w), maxf(r.z, r.w), b["h"], (b["color"] as Color).to_html(false)]
			n[k] = int(n.get(k, 0)) + 1
		print("MAP ", m)
		for k in n: print("  ", k, "  x", n[k])
	quit()
