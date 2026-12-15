extends SceneTree
func _init():
	var b = load("res://scripts/hunter_body.gd").make(load("res://assets/hunters/hunter_tee.glb"), 0)
	root.add_child(b)
	print("f_bone ", b._f_bone, " now ", b._f_now[1].size())
	for i in 30: b.step(0.016, Vector3.ZERO, false, 0.0, 0.0, false)
	print("now ", b._f_now[1])
	print("set ", b._f_set[1])
	var s: Skeleton3D = b.sk
	for n in ["Index1R","Index2R","Middle1R","Middle2R","Middle3R"]:
		var i = s.find_bone(n)
		print(n, " rest ", s.get_bone_rest(i).basis.get_euler()*57.3, " pose ", s.get_bone_pose(i).basis.get_euler()*57.3)
	quit()
