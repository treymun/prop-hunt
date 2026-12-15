extends SceneTree
func _initialize() -> void:
	for n in ["Lunchbox", "Pencil Case", "Water Bottle", "Binders", "Music Stand", "Snare Drum"]:
		var id := PropLibrary.id_of(n)
		var sc := load(PropLibrary.model_path(id)) as PackedScene
		var inst := sc.instantiate()
		var acc := [null]
		PropLibrary._mesh_aabb(inst, (inst as Node3D).transform.affine_inverse(), acc)
		var b: AABB = acc[0]
		var s := PropLibrary.size(id)
		var k := s.y / b.size.y
		print("%s model %s -> scaled to height %.2f: (%.2f, %.2f, %.2f) vs size %s" % [n, str(b.size), s.y, b.size.x * k, s.y, b.size.z * k, str(s)])
		inst.free()
	quit()
