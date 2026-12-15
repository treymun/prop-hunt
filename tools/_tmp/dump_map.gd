extends SceneTree
# Dumps a map definition's obstacles as AABBs: --map=N --out=FILE
# lines: kind x0 y0 z0 x1 y1 z1 label
func _initialize() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else ""
	var defs := [MapBuilder._def_warehouse(), MapBuilder._def_office(), MapBuilder._def_house(),
		MapBuilder._def_supermarket(), MapBuilder._def_playground(), MapBuilder._def_school()]
	var d: Dictionary = defs[int(args.get("map", "4"))]
	var lines := PackedStringArray()
	var wall_h := float(d["wall_h"])
	for w: Vector4 in d["walls"]:
		lines.append(_l("wall", AABB(Vector3(w.x - w.z / 2, 0, w.y - w.w / 2), Vector3(w.z, wall_h, w.w)), ""))
	for b: Dictionary in d["blocks"]:
		var r: Vector4 = b["r"]
		lines.append(_l("block", AABB(Vector3(r.x - r.z / 2, 0, r.y - r.w / 2), Vector3(r.z, float(b["h"]), r.w)), ""))
	for p: Dictionary in d.get("platforms", []):
		var r2: Vector4 = p["r"]
		var y := float(p["y"])
		var t := float(p.get("t", 0.1))
		lines.append(_l("plat", AABB(Vector3(r2.x - r2.z / 2, y - t / 2, r2.y - r2.w / 2), Vector3(r2.z, t, r2.w)), ""))
	for s in d.get("solids", []):
		var c: Vector3 = s[0]
		var sz: Vector3 = s[1]
		lines.append(_l("solid", AABB(c - sz / 2, sz), ""))
	for f in d.get("fixed_decoys", []):
		var id := int(f[0])
		lines.append(_l("decoy", _prop_box(id, f[1], float(f[2])), PropLibrary.prop_name(id).replace(" ", "_")))
	for t2 in d.get("scatter_blockers", []):
		var c2: Vector2 = t2[0]
		var r3 := float(t2[1])
		lines.append(_l("tree", AABB(Vector3(c2.x - r3 * 0.4, 0, c2.y - r3 * 0.4), Vector3(r3 * 0.8, 3.0, r3 * 0.8)), ""))
	for k in ["prop_spawn", "hunter_spawn"]:
		var sp: Vector3 = d[k]
		lines.append(_l(k, AABB(Vector3(sp.x - 2, 0, sp.z - 2), Vector3(4, 2, 4)), ""))
	for m in d.get("floor_marks", []):
		var rc: Rect2 = m[0]
		lines.append(_l("mark", AABB(Vector3(rc.position.x, 0, rc.position.y), Vector3(rc.size.x, 0.01, rc.size.y)), ""))
	for t3 in d.get("tints", []):
		var rt: Rect2 = t3[0]
		lines.append(_l("tint", AABB(Vector3(rt.position.x, 0, rt.position.y), Vector3(rt.size.x, 0.01, rt.size.y)), str(t3[t3.size() - 1])))
	var f2 := FileAccess.open(str(args.get("out", "user://dump.txt")), FileAccess.WRITE)
	f2.store_string("\n".join(lines) + "\n")
	f2.close()
	print("dumped %d" % lines.size())
	quit()


func _l(kind: String, b: AABB, label: String) -> String:
	return "%s %.3f %.3f %.3f %.3f %.3f %.3f %s" % [kind, b.position.x, b.position.y, b.position.z, b.end.x, b.end.y, b.end.z, label]


func _prop_box(id: int, pos: Vector3, yaw: float) -> AABB:
	var s := PropLibrary.size(id)
	var a := deg_to_rad(yaw)
	var w := absf(cos(a)) * s.x + absf(sin(a)) * s.z
	var dd := absf(sin(a)) * s.x + absf(cos(a)) * s.z
	return AABB(Vector3(pos.x - w / 2, pos.y, pos.z - dd / 2), Vector3(w, s.y, dd))
