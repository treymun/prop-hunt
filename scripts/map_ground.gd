class_name MapGround
extends RefCounted
## Two pictures of a map seen from above (1.22.0), made from its own boxes and floor tints: where grass
## grows (with its colour) and where the sky is open. The grass blades, wet ground and snow use them, so
## nothing grows on a path and no rain lands indoors. Same on every peer; costs a few ms per map.

const PX := 8 # pixels per metre


## The survey of a finished map, made once and kept with it.
static func of(map: Node3D, d: Dictionary) -> Dictionary:
	if not map.has_meta("survey"):
		map.set_meta("survey", survey(map, d))
	return map.get_meta("survey")


## {"half": metres covered each way, "grass": Image, "open": Image, "roofs": [AABB] with sky above them}
static func survey(map: Node3D, d: Dictionary) -> Dictionary:
	var reach := float(d["half"]) + 1.0
	var n := int(reach * 2.0) * PX
	var grass := Image.create(n, n, false, Image.FORMAT_RGBA8)
	var open := Image.create(n, n, false, Image.FORMAT_L8)
	grass.fill(Color(0, 0, 0, 0))
	open.fill(Color.WHITE)
	var half := float(d["half"])
	if str(d.get("floor_mat", "")) == "grass":
		_fill(grass, reach, Rect2(-half, -half, half * 2.0, half * 2.0), _opaque(d["floor_color"]))
	var flats: Array = [] # [height, rect, colour: see-through = no grass]
	for t: Array in d.get("tints", []):
		var y: float = float(t[2]) if t.size() > 2 and not (t[2] is String) else 0.01
		if y > 0.5:
			continue # an upper floor
		var kind := MapBuilder._tint_mat(t)
		if kind == "":
			kind = Materials.guess_floor(t[1])
		flats.append([y, t[0], _opaque(t[1]) if kind == "grass" else Color(0, 0, 0, 0)])
	for c: Array in d.get("checker", []):
		flats.append([0.026, c[0], Color(0, 0, 0, 0)])
	for m: Array in d.get("floor_marks", []):
		flats.append([float(m[2]) if m.size() > 2 else 0.034, m[0], Color(0, 0, 0, 0)])
	flats.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
	for f: Array in flats:
		_fill(grass, reach, f[1], f[2])
	var boxes: Array[AABB] = []
	for c in map.get_children():
		if c is StaticBody3D and not c.has_meta("prop_id"):
			var b := c as StaticBody3D
			for s in b.get_children():
				if s is CollisionShape3D and (s as CollisionShape3D).shape is BoxShape3D:
					var size := ((s as CollisionShape3D).shape as BoxShape3D).size
					boxes.append((b.transform * (s as CollisionShape3D).transform) * AABB(-size * 0.5, size))
	for p: Array in d.get("wall_panels", []):
		var ps: Vector3 = p[1]
		boxes.append(AABB((p[0] as Vector3) - ps * 0.5, ps))
	for b in boxes:
		var r := Rect2(b.position.x, b.position.z, b.size.x, b.size.z)
		if b.position.y < 0.25 and b.end.y > 0.03 and r.get_area() < half * half * 3.0:
			_fill(grass, reach, r.grow(0.05), Color(0, 0, 0, 0))
		if b.position.y > 1.9 and b.size.x * b.size.z > 1.2 and minf(b.size.x, b.size.z) > 0.5:
			_fill(open, reach, r, Color.BLACK)
	# indoors there is no lawn, whatever the floor below the tints is
	var g := grass.get_data()
	var o := open.get_data()
	for i in o.size():
		if o[i] < 128:
			g[i * 4 + 3] = 0
	grass.set_data(n, n, false, Image.FORMAT_RGBA8, g)
	var roofs: Array[AABB] = []
	for b in boxes:
		if b.position.y < 1.9 or b.size.x * b.size.z < 4.0 or minf(b.size.x, b.size.z) < 0.8:
			continue
		var mid := b.get_center()
		var under := false
		for c in boxes:
			if c.position.y > b.end.y - 0.01 and c.size.x * c.size.z > 4.0 and mid.x > c.position.x and mid.x < c.end.x \
					and mid.z > c.position.z and mid.z < c.end.z:
				under = true
				break
		if not under:
			roofs.append(b)
	roofs.sort_custom(func(a: AABB, b: AABB) -> bool: return a.size.x * a.size.z > b.size.x * b.size.z)
	return {"half": reach, "grass": grass, "open": open, "roofs": roofs}


static func _opaque(c: Color) -> Color:
	return Color(c.r, c.g, c.b, 1.0)


static func _fill(img: Image, reach: float, r: Rect2, c: Color) -> void:
	var a := Vector2i(((r.position + Vector2.ONE * reach) * PX).round())
	var b := Vector2i(((r.end + Vector2.ONE * reach) * PX).round())
	var px := Rect2i(a, b - a).intersection(Rect2i(Vector2i.ZERO, img.get_size()))
	if px.has_area():
		img.fill_rect(px, c)
