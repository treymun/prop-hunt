extends SceneTree
func _init():
	for f in ["hunter_tee","hunter_tie","laststand"]:
		var s = load("res://assets/hunters/%s.glb" % f).instantiate()
		var sk: Skeleton3D = s.find_children("*","Skeleton3D",true,false)[0]
		var m: MeshInstance3D = sk.find_children("*","MeshInstance3D",true,false)[0]
		print(f, " bones ", sk.get_bone_count(), " surf ", m.mesh.get_surface_count(), " ", m.mesh.surface_get_material(0).resource_name, "/", m.mesh.surface_get_material(1).resource_name, " vcol ", m.mesh.surface_get_material(1).vertex_color_use_as_albedo, " fmt ", m.mesh.surface_get_format(1))
		for b in ["LowerArmR","TwistAR","TwistBR","HandR","Index1R","Index2R","Index3R","Thumb1L","HandL"]:
			var i := sk.find_bone(b)
			var r := sk.get_bone_global_rest(i)
			print("  ", b, " parent ", sk.get_bone_name(sk.get_bone_parent(i)), " o ", r.origin.snapped(Vector3.ONE*0.001), " Y ", r.basis.y.snapped(Vector3.ONE*0.01), " Z ", r.basis.z.snapped(Vector3.ONE*0.01), " loc ", sk.get_bone_rest(i).origin.snapped(Vector3.ONE*0.0001), " e ", sk.get_bone_rest(i).basis.get_euler()*57.3)
		s.free()
	quit()
