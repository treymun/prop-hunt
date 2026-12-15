extends SceneTree
func _init():
	var s = load("res://assets/hunters/hunter_tee.glb").instantiate()
	var sk: Skeleton3D = s.find_children("*","Skeleton3D",true,false)[0]
	var m: MeshInstance3D = sk.find_children("*","MeshInstance3D",true,false)[0]
	print("binds ", m.skin.get_bind_count(), " bones ", sk.get_bone_count())
	for su in 2:
		var a := m.mesh.surface_get_arrays(su)
		var b = a[Mesh.ARRAY_BONES]; var w = a[Mesh.ARRAY_WEIGHTS]
		var c := {}
		for i in b.size():
			if w[i] > 0.0: 
				var nm := str(m.skin.get_bind_name(b[i])) + ":" + sk.get_bone_name(m.skin.get_bind_bone(b[i])) if m.skin.get_bind_bone(b[i]) >= 0 else str(m.skin.get_bind_name(b[i]))
				c[nm] = snappedf(c.get(nm, 0.0) + w[i], 0.1)
		print(su, " ", a[0].size(), " ", c)
	quit()
