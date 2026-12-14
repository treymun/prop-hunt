extends SceneTree
## Writes the people's meshes the way the game has them (normals and tangents after import) for tools/bake_cloth.py.
##   godot --headless --path . -s tools/people_mesh.gd -- --out=C:/dir     -> C:/dir/hunter_tie.mesh, ...


func _initialize() -> void:
	var out := "."
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
	for who: String in ["hunter_tie", "hunter_tee", "laststand"]:
		var scene: Node = (load("res://assets/hunters/%s.glb" % who) as PackedScene).instantiate()
		var mesh: Mesh = (scene.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh
		var a := mesh.surface_get_arrays(0)
		var f := FileAccess.open("%s/%s.mesh" % [out, who], FileAccess.WRITE)
		var at: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var index: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		f.store_32(at.size())
		f.store_32(index.size())
		f.store_buffer(at.to_byte_array())
		f.store_buffer((a[Mesh.ARRAY_NORMAL] as PackedVector3Array).to_byte_array())
		f.store_buffer((a[Mesh.ARRAY_TANGENT] as PackedFloat32Array).to_byte_array())
		f.store_buffer((a[Mesh.ARRAY_TEX_UV] as PackedVector2Array).to_byte_array())
		f.store_buffer((a[Mesh.ARRAY_COLOR] as PackedColorArray).to_byte_array())
		f.store_buffer(index.to_byte_array())
		print("[PH] %s: %d corners, %d triangles" % [who, at.size(), index.size() / 3])
		scene.free()
	quit()
