extends SceneTree
func _initialize():
	go.call_deferred()

func go():
	var st := load("res://assets/sfx/vo_hunt_1.ogg") as AudioStream
	var pb := st.instantiate_playback(); pb.start()
	var v := load("res://scripts/voice_chat.gd")
	var state := [0,0]; var n := 0; var err := 0.0; var sig := 0.0
	var pcm := PackedFloat32Array()
	var rate := AudioServer.get_mix_rate()
	var acc := 0.0; var c := 0; var at := 0.0
	for f in pb.mix_audio(1.0, int(rate*2.0)):
		acc += f.x+f.y; c += 1; at += 16000.0/rate
		if at >= 1.0: at -= 1.0; pcm.append(acc*0.5/c); acc=0.0; c=0
	var t0 := Time.get_ticks_usec(); var te := 0; var td := 0
	for i in pcm.size()/640:
		var s := pcm.slice(i*640,(i+1)*640)
		var a := Time.get_ticks_usec(); var p: PackedByteArray = v.encode(s,state,i); te += Time.get_ticks_usec()-a
		a = Time.get_ticks_usec(); var d: PackedFloat32Array = v.decode(p); td += Time.get_ticks_usec()-a
		for k in 640: err += (d[k]-s[k])*(d[k]-s[k]); sig += s[k]*s[k]
		n += 1
	print("packets %d size %d snr %.1f dB, encode %.0f us, decode %.0f us" % [n, 640/2+4, 10*log(sig/err)/log(10), te/float(n), td/float(n)])
	quit()
