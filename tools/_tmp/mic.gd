extends SceneTree
var t := 0.0
var n := 0
var t0 := 0
func _initialize():
	t0 = Time.get_ticks_msec()
	print("open: ", error_string(AudioServer.set_input_device_active(true)), " in ", Time.get_ticks_msec() - t0, " ms, rate ", AudioServer.get_input_mix_rate())
func _process(d):
	t += d
	var a := AudioServer.get_input_frames_available()
	if a > 0:
		if n == 0: print("first samples after ", Time.get_ticks_msec() - t0, " ms")
		n += AudioServer.get_input_frames(a).size()
	if t > 1.0:
		print("frames in 1 s: ", n)
		AudioServer.set_input_device_active(false)
		return true
	return false
