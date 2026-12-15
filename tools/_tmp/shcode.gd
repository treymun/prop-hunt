extends SceneTree
var m: StandardMaterial3D
var n := 0
var mi: MeshInstance3D
func _initialize() -> void:
	m = StandardMaterial3D.new()
	m.use_fov_override = true
	m.fov_override = 54.0
	m.use_z_clip_scale = true
	m.z_clip_scale = 0.3
	mi = MeshInstance3D.new()
	mi.mesh = BoxMesh.new()
	mi.material_override = m
	get_root().add_child(mi)
func _process(_d: float) -> bool:
	n += 1
	if n == 4:
		for x in m.get_method_list():
			if str(x.name).contains("shader"):
				print(x.name)
		var s: RID = RenderingServer.call("material_get_shader", m.get_rid()) if RenderingServer.has_method("material_get_shader") else RID()
		print(s, RenderingServer.shader_get_code(s) if s.is_valid() else "none")
	return n > 6
