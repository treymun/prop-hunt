extends SceneTree
## Checks MapDressing additions against each map's own layout: overlaps with walls, blocks,
## solids and fixed decoys, doorway clearance (1.3 m each side), spawn clearance (2 m) and
## the map edge; thin wall decor (frames, boards, clocks) must touch a wall and stay clear of
## windows. Prints one line per problem and a per-map summary.
##   godot --headless --path . -s tools/dress_check.gd

const DOOR_CLEAR := 1.3
const SPAWN_CLEAR := 2.0


func _initialize() -> void:
	var bases := [MapBuilder._def_warehouse(), MapBuilder._def_office(), MapBuilder._def_house(),
		MapBuilder._def_supermarket(), MapBuilder._def_playground(), MapBuilder._def_school()]
	var total := 0
	for m in bases.size():
		var base: Dictionary = bases[m]
		var extra: Dictionary = MapDressing.extra(m)
		var obstacles: Array = [] # [AABB, label]
		var wall_h := float(base["wall_h"])
		for w: Vector4 in base["walls"]:
			obstacles.append([AABB(Vector3(w.x - w.z / 2, 0, w.y - w.w / 2), Vector3(w.z, wall_h, w.w)), "wall"])
		for b: Dictionary in base["blocks"]:
			var r: Vector4 = b["r"]
			obstacles.append([AABB(Vector3(r.x - r.z / 2, 0, r.y - r.w / 2), Vector3(r.z, float(b["h"]), r.w)), "block"])
		for s in base.get("solids", []):
			var c: Vector3 = s[0]
			var sz: Vector3 = s[1]
			obstacles.append([AABB(c - sz / 2, sz), "solid"])
		for f in base.get("fixed_decoys", []):
			obstacles.append([_prop_box(int(f[0]), f[1], float(f[2])), "decoy " + PropLibrary.prop_name(int(f[0]))])
		for dw in base.get("doorways", []):
			var c2: Vector2 = dw[0]
			var wd := float(dw[1])
			var along_x := str(dw[2]) == "x"
			var sx := wd if along_x else DOOR_CLEAR * 2
			var sz2 := DOOR_CLEAR * 2 if along_x else wd
			obstacles.append([AABB(Vector3(c2.x - sx / 2, 0, c2.y - sz2 / 2), Vector3(sx, 2.2, sz2)), "doorway"])
		for key in ["prop_spawn", "hunter_spawn"]:
			var sp: Vector3 = base[key]
			obstacles.append([AABB(Vector3(sp.x - SPAWN_CLEAR, 0, sp.z - SPAWN_CLEAR), Vector3(SPAWN_CLEAR * 2, 2.0, SPAWN_CLEAR * 2)), key])
		var items: Array = [] # [AABB, label]
		for f in extra.get("fixed_decoys", []):
			items.append([_prop_box(int(f[0]), f[1], float(f[2])), "decoy %s @ %s" % [PropLibrary.prop_name(int(f[0])), str(f[1])]])
		for b: Dictionary in extra.get("blocks", []):
			var r: Vector4 = b["r"]
			if r.z < 0.2 and r.w < 0.2:
				continue # rack uprights: covered by their kick plate
			items.append([AABB(Vector3(r.x - r.z / 2, 0, r.y - r.w / 2), Vector3(r.z, float(b["h"]), r.w)), "block @ %s" % str(r)])
		for s in extra.get("solids", []):
			var c3: Vector3 = s[0]
			var sz3: Vector3 = s[1]
			items.append([AABB(c3 - sz3 / 2, sz3), "solid @ %s" % str(c3)])
		var half := float(base["half"]) - 0.25
		var bad := 0
		for it: Array in items:
			var box: AABB = it[0]
			box = box.grow(-0.02)
			if box.position.x < -half or box.end.x > half or box.position.z < -half or box.end.z > half:
				if m != 4 or absf(box.position.x) > 30.0:
					print("[map %d] %s: outside the map edge" % [m, it[1]])
					bad += 1
			for ob: Array in obstacles:
				if box.intersects(ob[0]):
					print("[map %d] %s: overlaps %s %s" % [m, it[1], ob[1], str(ob[0])])
					bad += 1
		for i in items.size():
			for j in range(i + 1, items.size()):
				var a: AABB = (items[i][0] as AABB).grow(-0.02)
				if a.intersects(items[j][0]):
					print("[map %d] %s: overlaps new %s" % [m, items[i][1], items[j][1]])
					bad += 1
		bad += _wall_decor(m, base, extra)
		print("[map %d] %s: %d new decoys, %d problems" % [m, base["name"], extra.get("fixed_decoys", []).size(), bad])
		total += bad
	print("DRESS CHECK: %d problems" % total)
	quit()


## Thin decor must have a wall (or the outer shell) within 12 cm behind it and must not cover
## a window or its ledge (window rect grown 25 cm).
func _wall_decor(m: int, base: Dictionary, extra: Dictionary) -> int:
	var boxes := MapBuilder._solid_boxes(MapBuilder.defs()[m]) # with the racks and cabinets added
	var shell := float(base["half"]) - 0.25
	var bad := 0
	for key in ["wall_panels", "lit_panels"]:
		for p in extra.get(key, []):
			var c: Vector3 = p[0]
			var s: Vector3 = p[1]
			var thin_x := s.x <= 0.06 and s.z > 0.1
			var thin_z := s.z <= 0.06 and s.x > 0.1
			if not (thin_x or thin_z) or s.y < 0.1:
				continue # rack beams and other 3D pieces
			var ok := absf(c.x) >= shell - 0.12 if thin_x else absf(c.z) >= shell - 0.12
			for dd: float in [0.03, 0.06, 0.09, 0.12]:
				for sg: float in [-1.0, 1.0]:
					var q := Vector2(c.x + (sg * dd if thin_x else 0.0), c.z + (sg * dd if thin_z else 0.0))
					if MapBuilder._blocked(boxes, base, q, c.y - 0.05, c.y + 0.05):
						ok = true
			if not ok:
				print("[map %d] %s @ %s: not on a wall" % [m, key, str(c)])
				bad += 1
			var box := AABB(c - s * 0.5, s)
			for w in base.get("windows", []):
				var wc: Vector3 = w[0]
				var ws: Vector3 = w[1]
				var along_x := int(round(float(w[2]))) % 180 == 0
				var wsz := Vector3(ws.x + 0.5, ws.y + 0.7, 0.6) if along_x else Vector3(0.6, ws.y + 0.7, ws.x + 0.5)
				if box.intersects(AABB(wc - wsz * 0.5, wsz)):
					print("[map %d] %s @ %s: covers a window" % [m, key, str(c)])
					bad += 1
	return bad


func _prop_box(id: int, pos: Vector3, yaw: float) -> AABB:
	var s := PropLibrary.size(id)
	var a := deg_to_rad(yaw)
	var w := absf(cos(a)) * s.x + absf(sin(a)) * s.z
	var d := absf(sin(a)) * s.x + absf(cos(a)) * s.z
	return AABB(Vector3(pos.x - w / 2, pos.y, pos.z - d / 2), Vector3(w, s.y, d))
