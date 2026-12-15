extends SceneTree
## Scratch: dress_check's overlap tests applied to the hand-placed decoys inside one rect.
func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var map_id := 5
	var r := Rect2(-8, -20, 16, 16)
	for a in args:
		if a.begins_with("--map="): map_id = int(a.substr(6))
		if a.begins_with("--rect="):
			var v := a.substr(7).split(",")
			r = Rect2(float(v[0]), float(v[1]), float(v[2]) - float(v[0]), float(v[3]) - float(v[1]))
	var d: Dictionary = MapBuilder.defs()[map_id]
	var wall_h := float(d["wall_h"])
	var obstacles: Array = []
	for w: Vector4 in d["walls"]:
		obstacles.append([AABB(Vector3(w.x - w.z / 2, 0, w.y - w.w / 2), Vector3(w.z, wall_h, w.w)), "wall %s" % str(w)])
	for b: Dictionary in d["blocks"]:
		var rr: Vector4 = b["r"]
		obstacles.append([AABB(Vector3(rr.x - rr.z / 2, 0, rr.y - rr.w / 2), Vector3(rr.z, float(b["h"]), rr.w)), "block %s" % str(rr)])
	for s in d.get("solids", []):
		obstacles.append([AABB(s[0] - s[1] / 2, s[1]), "solid"])
	for dw in d.get("doorways", []):
		var c2: Vector2 = dw[0]
		var wd := float(dw[1])
		var ax := str(dw[2]) == "x"
		var sx := wd if ax else 2.6
		var sz2 := 2.6 if ax else wd
		obstacles.append([AABB(Vector3(c2.x - sx / 2, 0, c2.y - sz2 / 2), Vector3(sx, 2.2, sz2)), "doorway %s" % str(c2)])
	var items: Array = []
	for f in d.get("fixed_decoys", []):
		var p: Vector3 = f[1]
		if r.has_point(Vector2(p.x, p.z)):
			items.append([_prop_box(int(f[0]), p, float(f[2])), "%s @ (%.2f, %.2f, %.2f) yaw %.0f" % [PropLibrary.prop_name(int(f[0])), p.x, p.y, p.z, float(f[2])]])
	var bad := 0
	for it: Array in items:
		var box: AABB = (it[0] as AABB).grow(-0.03)
		for ob: Array in obstacles:
			if box.intersects(ob[0]):
				print("%s: overlaps %s" % [it[1], ob[1]]); bad += 1
	for i in items.size():
		for j in range(i + 1, items.size()):
			if (items[i][0] as AABB).grow(-0.03).intersects((items[j][0] as AABB).grow(-0.03)):
				print("%s: overlaps %s" % [items[i][1], items[j][1]]); bad += 1
	print("WING CHECK: %d decoys, %d problems" % [items.size(), bad])
	quit()

func _prop_box(id: int, pos: Vector3, yaw: float) -> AABB:
	var s := PropLibrary.size(id)
	var a := deg_to_rad(yaw)
	var w := absf(cos(a)) * s.x + absf(sin(a)) * s.z
	var dd := absf(sin(a)) * s.x + absf(cos(a)) * s.z
	return AABB(Vector3(pos.x - w / 2, pos.y, pos.z - dd / 2), Vector3(w, s.y, dd))
