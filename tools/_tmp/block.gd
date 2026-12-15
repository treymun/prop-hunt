extends SceneTree
# what a player's capsule bumps into between two points: -- --map=2 --from=x,y,z --to=x,y,z
var n := 0
var map: Node3D
func v(k: String) -> Vector3:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--" + k + "="):
			var s := a.split("=")[1].split(",")
			return Vector3(float(s[0]), float(s[1]), float(s[2]))
	return Vector3.ZERO
func _initialize() -> void:
	var mid := 2
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--map="): mid = int(a.split("=")[1])
	map = MapBuilder.build(_h(), mid)
func _h() -> Node3D:
	var h := Node3D.new()
	root.add_child(h)
	return h
func _process(_d: float) -> bool:
	n += 1
	if n < 10: return false
	var space := root.world_3d.direct_space_state
	var c := CapsuleShape3D.new(); c.radius = 0.4; c.height = 1.75
	var a := v("from"); var b := v("to")
	for lift in [0.06, 0.2, 0.35]:
		var q := PhysicsShapeQueryParameters3D.new()
		q.shape = c
		q.collision_mask = 0xffffffff
		q.transform = Transform3D(Basis(), a + Vector3.UP * (0.875 + lift))
		q.motion = b - a
		var f := space.cast_motion(q)
		print("lift ", lift, " free ", f)
		q.transform.origin += (b - a) * minf(f[1] + 0.02, 1.0)
		q.motion = Vector3.ZERO
		for h in space.intersect_shape(q, 8):
			var o: Node = h["collider"]
			var sh: CollisionShape3D = o.shape_owner_get_owner(o.shape_find_owner(h["shape"]))
			print("   ", map.get_path_to(o), " ", sh.shape.get_class(), " ", (sh.shape as BoxShape3D).size if sh.shape is BoxShape3D else "", " at ", sh.global_position, " meta ", o.get_meta_list(), " layer ", o.collision_layer)
	return true
