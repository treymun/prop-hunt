extends SceneTree
## Draws a top-down floor plan of a map definition to a PNG, for planning map work:
## walls (dark), boundary (black), blocks (brown), solids (grey), fixed decoys and dressing (blue),
## doorways (green), room outlines with names, and a 1 m / 5 m grid with coordinates.
##   godot --headless --path . -s tools/map_plan.gd -- --map=0 --out=C:/tmp/plan0.png [--upper]
## --upper draws only things above 2.5 m (the House's upper floor).

const PX := 14.0


func _initialize() -> void:
	var map_id := 0
	var out := "user://plan.png"
	var upper := false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--map="):
			map_id = int(a.substr(6))
		elif a.begins_with("--out="):
			out = a.substr(6)
		elif a == "--upper":
			upper = true
	var d: Dictionary = MapBuilder.defs()[map_id]
	var half: float = float(d["half"])
	var size := int(half * 2.0 * PX)
	var img := Image.create(size, size, false, Image.FORMAT_RGB8)
	img.fill(Color(0.96, 0.96, 0.94))
	var to_px := func(x: float, z: float) -> Vector2i:
		return Vector2i(int((x + half) * PX), int((z + half) * PX))
	var rect_fill := func(cx: float, cz: float, w: float, dd: float, c: Color) -> void:
		var a: Vector2i = to_px.call(cx - w / 2.0, cz - dd / 2.0)
		var b: Vector2i = to_px.call(cx + w / 2.0, cz + dd / 2.0)
		img.fill_rect(Rect2i(a, (b - a).max(Vector2i.ONE)).intersection(Rect2i(0, 0, size, size)), c)
	# grid
	for i in range(int(-half), int(half) + 1):
		var c := Color(0.75, 0.75, 0.75) if i % 5 == 0 else Color(0.88, 0.88, 0.88)
		if i == 0:
			c = Color(0.55, 0.55, 0.55)
		var p: Vector2i = to_px.call(float(i), float(i))
		img.fill_rect(Rect2i(p.x, 0, 1, size), c)
		img.fill_rect(Rect2i(0, p.y, size, 1), c)
	var lo := 2.5 if upper else -1.0
	var hi := 99.0 if upper else 2.5
	# tints/rooms outlines
	for rn in d.get("room_names", []):
		var r: Rect2 = rn[0]
		if (float(rn[2]) >= 2.5) != upper:
			continue
		var a: Vector2i = to_px.call(r.position.x, r.position.y)
		var b: Vector2i = to_px.call(r.end.x, r.end.y)
		for e in [Rect2i(a.x, a.y, b.x - a.x, 2), Rect2i(a.x, b.y - 2, b.x - a.x, 2),
				Rect2i(a.x, a.y, 2, b.y - a.y), Rect2i(b.x - 2, a.y, 2, b.y - a.y)]:
			img.fill_rect((e as Rect2i).intersection(Rect2i(0, 0, size, size)), Color(0.9, 0.6, 0.2))
	if not upper:
		for w: Vector4 in d["walls"]:
			rect_fill.call(w.x, w.y, w.z, w.w, Color(0.25, 0.25, 0.28))
	for s in d.get("solids", []):
		var c: Vector3 = s[0]
		var sz: Vector3 = s[1]
		if c.y - sz.y / 2.0 < hi and c.y + sz.y / 2.0 > lo and sz.y > 0.25:
			rect_fill.call(c.x, c.z, sz.x, sz.z, Color(0.55, 0.55, 0.58))
	for b: Dictionary in d["blocks"]:
		var r: Vector4 = b["r"]
		if not upper:
			rect_fill.call(r.x, r.y, r.z, r.w, Color(0.62, 0.45, 0.3))
	for pf: Dictionary in d.get("platforms", []):
		var pr: Vector4 = pf["r"]
		var y := float(pf["y"])
		if upper and y > 2.5 and y < 4.0:
			rect_fill.call(pr.x, pr.y, pr.z, pr.w, Color(0.85, 0.82, 0.7))
	for key in ["fixed_decoys", "shelf_dressing", "set_dressing"]:
		for fd in d.get(key, []):
			var pos: Vector3 = fd[1]
			if pos.y < lo or pos.y > hi:
				continue
			var ps := PropLibrary.size(int(fd[0]))
			rect_fill.call(pos.x, pos.z, maxf(ps.x, 0.2), maxf(ps.z, 0.2),
				Color(0.2, 0.4, 0.85) if key == "fixed_decoys" else Color(0.45, 0.65, 0.95))
	for dw in d.get("doorways", []):
		var c2: Vector2 = dw[0]
		var wdt := float(dw[1])
		if str(dw[2]) == "x":
			rect_fill.call(c2.x, c2.y, wdt, 0.6, Color(0.2, 0.8, 0.3))
		else:
			rect_fill.call(c2.x, c2.y, 0.6, wdt, Color(0.2, 0.8, 0.3))
	var ps2: Vector3 = d["prop_spawn"]
	var hs: Vector3 = d["hunter_spawn"]
	rect_fill.call(ps2.x, ps2.z, 1.0, 1.0, Color(0.1, 0.8, 0.9))
	rect_fill.call(hs.x, hs.z, 1.0, 1.0, Color(0.9, 0.1, 0.1))
	img.save_png(out)
	print("[PH] plan: map %d -> %s (%d px)" % [map_id, out, size])
	quit()
