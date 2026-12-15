extends SceneTree
func _init():
	for m in ClassDB.class_get_method_list("AudioServer", true):
		if "input" in m.name or "capture" in m.name: print(m.name, " ", m.args.map(func(a): return a.name), " -> ", m.return.type)
	print(ClassDB.class_exists("AudioEffectCapture"), " drv ", AudioServer.get_driver_name())
	print(AudioServer.get_input_device_list())
	for m in ClassDB.class_get_method_list("AudioStreamGeneratorPlayback", true): print(m.name)
	quit()
