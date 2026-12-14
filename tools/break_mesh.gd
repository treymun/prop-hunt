extends SceneTree
## Writes every prop the way the game shows it (fitted, turned, floor at 0, metres) for tools/blender/break_props.py.
##   godot --headless --path . -s tools/break_mesh.gd -- --out=C:/dir     -> C:/dir/<id>.prop (its surfaces) and C:/dir/props.json


func _initialize() -> void:
	var out := "."
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
	var list: Array = []
	for id in PropLibrary.count():
		var src: Array = []
		var vis := PropLibrary.make_visual(id)
		Fx._collect(vis, Transform3D(), src)
		var f := FileAccess.open("%s/%d.prop" % [out, id], FileAccess.WRITE)
		var looks: Array = []
		for part: Array in src:
			var a: Array = part[0]
			var xf: Transform3D = part[1]
			var at: PackedVector3Array = xf * (a[Mesh.ARRAY_VERTEX] as PackedVector3Array)
			var nb := xf.basis.inverse().transposed()
			var nrm: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
			for i in nrm.size():
				nrm[i] = (nb * nrm[i]).normalized()
			var uv := PackedVector2Array()
			if a[Mesh.ARRAY_TEX_UV] != null:
				uv = a[Mesh.ARRAY_TEX_UV]
			uv.resize(at.size())
			var index := PackedInt32Array()
			if a[Mesh.ARRAY_INDEX] != null:
				index = a[Mesh.ARRAY_INDEX]
			if index.is_empty():
				index = PackedInt32Array(range(at.size()))
			f.store_32(at.size())
			f.store_32(index.size())
			f.store_buffer(at.to_byte_array())
			f.store_buffer(nrm.to_byte_array())
			f.store_buffer(uv.to_byte_array())
			f.store_buffer(index.to_byte_array())
			var m := part[2] as BaseMaterial3D
			var t: Texture2D = m.albedo_texture if m else null
			looks.append({"name": m.resource_name if m else "", "color": m.albedo_color.to_html() if m else "ffffff",
				"picture": t.resource_path if t else "", "flipped": xf.basis.determinant() < 0.0, "clear": m.transparency if m else 0})
		vis.free()
		var s := PropLibrary.size(id)
		list.append({"id": id, "name": PropLibrary.prop_name(id), "size": [s.x, s.y, s.z], "material": PropFeel.material(id),
			"model": ResourceLoader.exists(PropLibrary.model_path(id)), "kilos": PropFeel.kilos(id), "surfaces": looks})
	var j := FileAccess.open(out + "/props.json", FileAccess.WRITE)
	j.store_string(JSON.stringify(list, "\t"))
	print("[PH] %d props written to %s" % [list.size(), out])
	quit()
