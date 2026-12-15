extends SceneTree
func _initialize() -> void:
	var m: Node = (load("res://assets/arms/arms.glb") as PackedScene).instantiate()
	for mi: MeshInstance3D in m.find_children("*", "MeshInstance3D", true, false):
		print(mi.name, " surfaces ", mi.mesh.get_surface_count(), " aabb ", mi.mesh.get_aabb())
		if str(mi.name) == "WatchFace":
			var a := mi.mesh.surface_get_arrays(0)
			print(a[Mesh.ARRAY_VERTEX], a[Mesh.ARRAY_TEX_UV], a[Mesh.ARRAY_NORMAL], a[Mesh.ARRAY_INDEX])
	quit()
