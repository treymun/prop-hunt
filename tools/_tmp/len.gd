extends SceneTree
func _initialize() -> void:
	for k in ["hunt_loop", "lobby_loop", "laststand_loop", "heartbeat_loop"]:
		var s: AudioStream = load("res://assets/sfx/%s.ogg" % k)
		print("%s: %.3f s" % [k, s.get_length()])
	quit()
