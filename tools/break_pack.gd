extends SceneTree
## Packs the pieces tools/blender/break_props.py cut (C:/work/<id>.brk) into assets/breaks/<name>.res.
##   godot --headless --path . -s tools/break_pack.gd -- --in=C:/work [--only=12,40]


func _initialize() -> void:
	var dir := "."
	var only: Array = []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--in="):
			dir = a.trim_prefix("--in=")
		elif a.begins_with("--only="):
			only = Array(a.trim_prefix("--only=").split(","))
	var bytes := 0
	var done := 0
	DirAccess.make_dir_recursive_absolute(BreakData.DIR)
	for id in PropLibrary.count():
		if not only.is_empty() and not only.has(str(id)):
			continue
		var f := FileAccess.open("%s/%d.brk" % [dir, id], FileAccess.READ)
		if f == null:
			print("[PH] breaks: no pieces for %s" % PropLibrary.prop_name(id))
			continue
		var d := _read(f)
		if d == null:
			print("[PH] breaks: %s cannot be read" % PropLibrary.prop_name(id))
			continue
		var err := ResourceSaver.save(d, BreakData.path(id), ResourceSaver.FLAG_COMPRESS)
		if err != OK:
			print("[PH] breaks: %s not saved, %s" % [PropLibrary.prop_name(id), error_string(err)])
			continue
		done += 1
		bytes += FileAccess.open(BreakData.path(id), FileAccess.READ).get_length()
	print("[PH] breaks: %d props packed, %.1f MB" % [done, bytes / 1048576.0])
	quit()


func _read(f: FileAccess) -> BreakData:
	if f.get_32() != 0x334b5242:
		return null
	var d := BreakData.new()
	var pieces := f.get_32()
	var surfaces := f.get_32()
	for i in pieces:
		d.centre.append(_v3(f, 1)[0])
		d.reach.append(f.get_float())
		d.mass.append(f.get_float())
		d.spread.append(f.get_float())
		d.stuff.append(f.get_32())
		d.tone.append(Color(f.get_float(), f.get_float(), f.get_float()))
		d.bow_turn.append(Vector4(f.get_float(), f.get_float(), f.get_float(), f.get_float()))
		d.bow_shape.append(Vector4(f.get_float(), f.get_float(), f.get_float(), f.get_float()))
		d.points.append_array(_v3(f, BreakData.POINTS))
	d.mesh = ArrayMesh.new()
	for s in surfaces:
		var n := f.get_32()
		var m := f.get_32()
		if n == 0:
			continue
		var at := _v3(f, n)
		var normal := _v3(f, n)
		var flat := f.get_buffer(n * 8).to_float32_array()
		var rgba := f.get_buffer(n * 4)
		var piece := f.get_buffer(n * 4).to_int32_array()
		var index := f.get_buffer(m * 4).to_int32_array()
		var uv := PackedVector2Array()
		var color := PackedColorArray()
		uv.resize(n)
		color.resize(n)
		for i in n:
			uv[i] = Vector2(flat[i * 2], flat[i * 2 + 1])
			color[i] = Color8(rgba[i * 4], rgba[i * 4 + 1], rgba[i * 4 + 2], rgba[i * 4 + 3])
		BreakData.add_surface(d.mesh, BreakData.surface(at, normal, uv, color, piece, index))
		d.mesh.surface_set_name(d.mesh.get_surface_count() - 1, str(s)) # (which surface of the prop it belongs to)
	_fewer_digits(d.mesh)
	return d


## Half the size on disk: 12 bits are plenty for a place in a prop, 9 for a normal, 12 for the picture. Equal digits pack away to nothing.
func _fewer_digits(m: ArrayMesh) -> void:
	var rows: Array = m.get("_surfaces")
	for row: Dictionary in rows:
		var n: int = row["vertex_count"]
		var v: PackedByteArray = row["vertex_data"]
		for i in n:
			for j in 3:
				_cut(v, i * 8 + j * 2, 4)
			_cut(v, n * 8 + i * 4, 7)
			_cut(v, n * 8 + i * 4 + 2, 7)
		row["vertex_data"] = v
		var a: PackedByteArray = row["attribute_data"]
		var stride := a.size() / n # colour 4, picture 4, piece 4
		for i in n:
			var bits := 4 if a[i * stride + 3] == 0 else 5 # (the insides' own pictures are coarse ones)
			_cut(a, i * stride + 4, bits)
			_cut(a, i * stride + 6, bits)
		row["attribute_data"] = a
	m.set("_surfaces", rows)


func _cut(b: PackedByteArray, at: int, bits: int) -> void:
	b.encode_u16(at, mini(b.decode_u16(at) + (1 << bits >> 1), 65535) >> bits << bits)


func _v3(f: FileAccess, n: int) -> PackedVector3Array:
	var a := f.get_buffer(n * 12).to_float32_array()
	var out := PackedVector3Array()
	out.resize(n)
	for i in n:
		out[i] = Vector3(a[i * 3], a[i * 3 + 1], a[i * 3 + 2])
	return out
