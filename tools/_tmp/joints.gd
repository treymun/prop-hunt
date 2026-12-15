extends SceneTree
func _init() -> void:
	_go.call_deferred()
func _go() -> void:
	for look in [0, 1, 2]:
		var b: Node3D = PropLibrary.make_lobby_visual(look)
		get_root().add_child(b)
		for i in HunterBody.COUNT:
			print("L %d %s %s" % [look, HunterBody.NAMES[i], b._j[i]])
		print("L front ", b.mesh.get_aabb())
	quit()
