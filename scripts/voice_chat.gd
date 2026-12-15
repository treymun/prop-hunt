class_name VoiceChat
extends Node
## Voice chat by distance (1.24.0). A child of the game on every peer.
##   Hold the talk key (B) and players near you hear you from where you stand, muffled by walls. In the
##   lobby and after a round everybody hears everybody. Players who are out talk to each other only.
##   A hiding prop that is heard by a hunter for a second scores like a small taunt: talking is a taunt too.
## Path: microphone -> 16 kHz mono -> 4 bit ADPCM in 40 ms packets (about 8 kB/s) -> the server, which
## passes each packet only to the players who may hear it -> played at the speaker's place.
## The microphone opens when the talk key goes down and closes a few seconds after it was last used.
## Nothing is stored anywhere.

const RATE := 16000
const FRAME := 640 # samples in a packet (40 ms)
const HEAD := 4 # bytes: where the decoder starts (2), its step, the packet's number
const PACKET := HEAD + FRAME / 2
const LINGER := 4000 # ms the microphone stays open after the key was let go
const QUIET := 0.004 # softer than this (RMS) is an empty room: nothing is sent
const HANG := 8 # packets still sent after the voice stops
const LEAD := 0.09 # s of silence in front of a voice, so a late packet leaves no hole
const VOICED := 22 # a packet whose decoder step is under this holds no voice (the server's check)

const STEPS: Array[int] = [7, 8, 9, 10, 11, 12, 13, 14, 16, 17, 19, 21, 23, 25, 28, 31, 34, 37, 41, 45, 50, 55, 60, 66,
	73, 80, 88, 97, 107, 118, 130, 143, 157, 173, 190, 209, 230, 253, 279, 307, 337, 371, 408, 449, 494, 544, 598, 658,
	724, 796, 876, 963, 1060, 1166, 1282, 1411, 1552, 1707, 1878, 2066, 2272, 2499, 2749, 3024, 3327, 3660, 4026, 4428,
	4871, 5358, 5894, 6484, 7132, 7845, 8630, 9493, 10442, 11487, 12635, 13899, 15289, 16818, 18500, 20350, 22385, 24623,
	27086, 29794, 32767]
const TURN: Array[int] = [-1, -1, -1, -1, 2, 4, 6, 8]


## A player we hear.
class Speaker:
	var id := 0
	var node: AudioStreamPlayer3D
	var out: AudioStreamGeneratorPlayback
	var last := 0 # ms of the last packet
	var number := -1
	var level := 0.0
	var flat := false
	var near_t := 0.0
	var packets := 0
	var began := 0 # ms (1.32.0): when this stretch of talking began


var game: Node
var talking := false # the key is down and the microphone works
var level := 0.0 # how loud we are, 0..1 (for the HUD)
var mic_trouble := "" # shown instead when the microphone cannot be opened
var muted := {} # names we do not want to hear (this session)
var speakers := {} # peer id -> Speaker

var _told := false # the server knows whether we want voices
var _open := false
var _used := 0 # ms: the key was last down
var _testing := false # the settings page shows the level without sending
var _toggled := false # (1.32.0) "press to talk": talking is on
var _sending := false # (1.32.0) the microphone is open for the game (with an open mic: even while quiet)
var _retry_ms := 0
var _acc := 0.0
var _acc_n := 0
var _acc_at := 0.0
var _hp_x := 0.0
var _hp_y := 0.0
var _peak := 0.1
var _wait := PackedFloat32Array() # 16 kHz samples not sent yet
var _hang := 0
var _number := 0
var _enc := [0, 0] # the encoder's value and step

var _ears := {} # server: peer id -> true: wants to hear voices
var _talk := {} # server: peer id -> [voiced packets in a row, ms of the last]
var _flow := {} # server: peer id -> [ms the second began, packets in it]
var _relayed := 0

var _fake: AudioStreamPlayback # --voice-test=FILE: that sound is the microphone
var _fake_left := 0.0
var _save := PackedFloat32Array() # --voice-save=FILE
var _log_t := 0.0


func _exit_tree() -> void:
	_close_mic()
	if Net.args.has("voice-save") and not _save.is_empty():
		var wav := AudioStreamWAV.new()
		wav.format = AudioStreamWAV.FORMAT_16_BITS
		wav.mix_rate = RATE
		var b := PackedByteArray()
		b.resize(_save.size() * 2)
		for i in _save.size():
			b.encode_s16(i * 2, clampi(roundi(_save[i] * 32767.0), -32768, 32767))
		wav.data = b
		print("[PH] voice saved: %s" % error_string(wav.save_to_wav(str(Net.args["voice-save"]))))


## Can this player hear voices at all? (The server sends none to bots and to players who turned it off.)
static func can_hear() -> bool:
	if Net.args.has("voice-save"):
		return true
	return Settings.voice_chat and not Net.dedicated and not Fx.off() and not Net.args.has("practice-bot")


## Tell the server whether we want voices (on joining and when the setting changes).
func set_ears() -> void:
	if multiplayer.has_multiplayer_peer() and multiplayer.multiplayer_peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED:
		_told = true
		_set_ears.rpc_id(1, can_hear())
	if not can_hear():
		for id in speakers.keys():
			_drop(id)


@rpc("any_peer", "call_local", "reliable")
func _set_ears(on: bool) -> void:
	if multiplayer.is_server():
		_ears[multiplayer.get_remote_sender_id()] = on


func _process(delta: float) -> void:
	if game == null: # (1.32.0) the main menu's microphone test: no game, nobody to send to
		_microphone()
		return
	if not _told and game.local_player() != null:
		set_ears()
	_listen(delta)
	if Net.args.has("voice-test"):
		_fake_mic(delta)
	elif not Net.dedicated:
		_microphone()
	if Net.args.has("voice-log"):
		_log_t += delta
		if _log_t > 5.0:
			_log_t = 0.0
			for id in speakers:
				print("[PH] %s: hears %s (%d packets, %s)" % [Net.local_name, Net.player_name(id), speakers[id].packets,
					"everywhere" if speakers[id].flat else "from its place"])
			if _relayed > 0:
				print("[PH] voice: %d packets passed on in 5 s" % _relayed)
				_relayed = 0


# ------------------------------------------------------------------ talking

func _microphone() -> void:
	var now := Time.get_ticks_msec()
	var typing := game != null and _typing()
	var mode := Settings.voice_mode
	if mode == 1 and Input.is_action_just_pressed("voice") and not typing:
		_toggled = not _toggled
	var key: bool = game != null and Settings.voice_chat and not typing and \
		(Input.is_action_pressed("voice") if mode == 0 else (_toggled if mode == 1 else true))
	if key or _testing:
		_used = now
		if not _open and now >= _retry_ms:
			_open_mic()
			if not _open:
				_retry_ms = now + 3000 # (1.32.0: it tried again every frame, and said so in the log)
	_sending = key and _open
	talking = _sending and (mode != 2 or _hang > 0)
	if not _open:
		level = 0.0
		return
	var n := AudioServer.get_input_frames_available()
	if n > 0:
		var got := AudioServer.get_input_frames(n)
		if _sending or _testing:
			_take(got, AudioServer.get_input_mix_rate())
	if not _sending:
		_wait.clear()
		_hang = 0
		if not _testing:
			level = 0.0
			if now - _used > LINGER:
				_close_mic()


func _typing() -> bool:
	var f := get_viewport().gui_get_focus_owner()
	return (f is LineEdit and (f as LineEdit).is_editing()) or f is TextEdit


func _open_mic() -> void:
	if Settings.mic_device != AudioServer.input_device and AudioServer.get_input_device_list().has(Settings.mic_device):
		AudioServer.input_device = Settings.mic_device
	var err := AudioServer.set_input_device_active(true)
	_open = err == OK
	mic_trouble = "" if _open else "No microphone found"
	if not _open:
		print("[PH] microphone: %s" % error_string(err))
		_used = 0


func _close_mic() -> void:
	if _open:
		_open = false
		AudioServer.set_input_device_active(false)


## The settings page's level meter.
func test_mic(on: bool) -> void:
	_testing = on


## Another microphone was picked.
func reset_mic() -> void:
	_close_mic()


## Samples from the microphone: down to 16 kHz, no hum, about the same loudness for everybody.
func _take(frames: PackedVector2Array, rate: float) -> void:
	var step := RATE / maxf(rate, 8000.0)
	var boost := Settings.mic_boost
	for v in frames:
		_acc += v.x + v.y
		_acc_n += 1
		_acc_at += step
		if _acc_at >= 1.0:
			_acc_at -= 1.0
			var x := _acc * 0.5 / _acc_n * boost
			_acc = 0.0
			_acc_n = 0
			_hp_y = x - _hp_x + 0.965 * _hp_y
			_hp_x = x
			_wait.append(_hp_y)
	while _wait.size() >= FRAME:
		var part := _wait.slice(0, FRAME)
		_wait = _wait.slice(FRAME)
		_frame(part)


func _frame(s: PackedFloat32Array) -> void:
	var sum := 0.0
	var top := 0.0
	for v in s:
		sum += v * v
		top = maxf(top, absf(v))
	var rms := sqrt(sum / s.size())
	level = maxf(clampf(rms * 6.0, 0.0, 1.0), level * 0.7)
	if rms > (maxf(QUIET, Settings.mic_gate) if Settings.voice_mode == 2 else QUIET):
		_hang = HANG
		_peak = maxf(top, lerpf(_peak, top, 0.04)) # quick to turn down, slow to turn up
	elif _hang > 0:
		_hang -= 1
	if _hang <= 0 or not _sending:
		return
	var gain := clampf(0.6 / maxf(_peak, 0.02), 0.5, 6.0)
	for i in s.size():
		s[i] = clampf(s[i] * gain, -1.0, 1.0)
	var packet := encode(s, _enc, _number)
	_number = (_number + 1) % 256
	if multiplayer.is_server():
		_relay(1, packet)
	elif multiplayer.multiplayer_peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED:
		_speak.rpc_id(1, packet)


## Test: a sound file takes the microphone's place.
func _fake_mic(delta: float) -> void:
	var when := str(Net.args.get("voice-when", "hunt"))
	talking = game.phase == (PH.Phase.LOBBY if when == "lobby" else PH.Phase.HUNTING)
	_sending = talking # (1.32.0: _frame sends only while the microphone is open for the game)
	if not talking:
		_fake_left = 1.0
		level = 0.0
		return
	_fake_left -= delta
	if _fake_left > 0.0:
		return
	if _fake == null or not _fake.is_playing():
		var s: AudioStream = load(str(Net.args["voice-test"])).duplicate()
		if "loop" in s:
			s.loop = true
		_fake = s.instantiate_playback()
		_fake.start()
	_take(_fake.mix_audio(1.0, mini(int(delta * AudioServer.get_mix_rate()), 9600)), AudioServer.get_mix_rate())


# ------------------------------------------------------------------ the server passes it on

@rpc("any_peer", "call_remote", "unreliable_ordered", 2)
func _speak(packet: PackedByteArray) -> void:
	if multiplayer.is_server():
		_relay(multiplayer.get_remote_sender_id(), packet)


func _relay(id: int, packet: PackedByteArray) -> void:
	var p: Node = game.get_player(id)
	if p == null or packet.size() != PACKET:
		return
	var now := Time.get_ticks_msec()
	var flow: Array = _flow.get_or_add(id, [now, 0])
	if now - int(flow[0]) >= 1000:
		flow[0] = now
		flow[1] = 0
	flow[1] += 1
	if flow[1] > 40: # (25 a second when all is well)
		return
	for q in game.all_players():
		if q == p or not _ears.get(q.peer_id, false):
			continue
		var how := hears(p, q)
		if how == 0:
			continue
		_relayed += 1
		if q.peer_id == 1:
			_hear(id, how == 2, packet)
		else:
			_hear_rpc.rpc_id(q.peer_id, id, how == 2, packet)
	if p.alive and game.phase == PH.Phase.HUNTING and p.is_prop_now():
		_count_taunt(p, packet, now)


## Server: does q hear p? 0 no, 1 from p's place, 2 as if beside them.
func hears(p: Node, q: Node) -> int:
	if game.phase != PH.Phase.HIDING and game.phase != PH.Phase.HUNTING:
		return 2
	if game.gunning(): # a side hears its own people anywhere, the others only near them
		if game.fight.teams() and p.side == q.side or game.fight.mode == PH.Mode.ZOMBIES:
			return 2
		return 1 if p.alive and q.global_position.distance_to(p.global_position) < PH.VOICE_RANGE else 0
	if not p.alive:
		return 0 if q.alive else 2 # out: only the others who are out
	if q.alive and game.phase == PH.Phase.HIDING and p.team != q.team:
		return 0 # hunters are blindfolded, and deaf too
	var ears: Vector3 = q.global_position if q.alive else q.sync_pos
	return 1 if ears.distance_to(p.global_position) < PH.VOICE_RANGE else 0


## Server: a prop that talks where a hunter can hear it has taunted.
func _count_taunt(p: Node, packet: PackedByteArray, now: int) -> void:
	if packet[2] < VOICED:
		return
	var t: Array = _talk.get_or_add(p.peer_id, [0, now])
	if now - int(t[1]) > 2000:
		t[0] = 0
	t[0] += 1
	t[1] = now
	if t[0] < PH.VOICE_TAUNT_PACKETS or now - p.last_taunt_ms < int(PH.VOICE_TAUNT_COOLDOWN * 1000.0):
		return
	for q in game.all_players():
		if q.alive and q.team == PH.Team.HUNTER and q.global_position.distance_to(p.global_position) < PH.VOICE_RANGE:
			t[0] = 0
			p.server_voice_taunt()
			return


# ------------------------------------------------------------------ hearing

@rpc("authority", "call_remote", "unreliable_ordered", 2)
func _hear_rpc(id: int, flat: bool, packet: PackedByteArray) -> void:
	_hear(id, flat, packet)


func _hear(id: int, flat: bool, packet: PackedByteArray) -> void:
	if packet.size() != PACKET or not can_hear() or muted.has(Net.player_name(id)):
		return
	var s: Speaker = speakers.get(id)
	if s == null:
		s = Speaker.new()
		s.id = id
		s.node = AudioStreamPlayer3D.new()
		var g := AudioStreamGenerator.new()
		g.mix_rate_mode = AudioStreamGenerator.MIX_RATE_CUSTOM
		g.mix_rate = RATE
		g.buffer_length = 0.6
		s.node.stream = g
		s.node.unit_size = PH.VOICE_UNIT_SIZE
		s.node.max_db = 3.0
		add_child(s.node)
		speakers[id] = s
		print("[PH] %s: hears %s talk (%s)" % [Net.local_name, Net.player_name(id), "everywhere" if flat else "from its place"])
	var now := Time.get_ticks_msec()
	if s.number >= 0 and now - s.last < 1000 and (packet[3] - s.number + 256) % 256 > 200:
		return # an old one
	s.number = packet[3]
	if now - s.last > 350:
		s.began = now
	s.last = now
	s.packets += 1
	if flat != s.flat or not s.node.playing:
		s.flat = flat
		s.node.attenuation_model = AudioStreamPlayer3D.ATTENUATION_DISABLED if flat else AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
		s.node.panning_strength = 0.0 if flat else 1.0
		s.node.max_distance = 0.0 if flat else PH.VOICE_RANGE
		s.near_t = 0.0
		_place(s)
	var pcm := decode(packet)
	if Net.args.has("voice-save"):
		_save.append_array(pcm)
	var sum := 0.0
	var frames := PackedVector2Array()
	frames.resize(pcm.size())
	for i in pcm.size():
		frames[i] = Vector2(pcm[i], pcm[i])
		sum += pcm[i] * pcm[i]
	s.level = maxf(clampf(sqrt(sum / pcm.size()) * 5.0, 0.0, 1.0), s.level * 0.7)
	if not s.node.playing:
		s.node.play()
		s.out = s.node.get_stream_playback()
		var lead := PackedVector2Array()
		lead.resize(int(LEAD * RATE))
		s.out.push_buffer(lead)
	if s.out != null and s.out.can_push_buffer(frames.size()):
		s.out.push_buffer(frames)


func _listen(delta: float) -> void:
	var now := Time.get_ticks_msec()
	for id: int in speakers.keys():
		var s: Speaker = speakers[id]
		if now - s.last > 700:
			s.level = 0.0
			if s.node.playing:
				s.node.stop()
				s.out = null
			if game.get_player(id) == null:
				_drop(id)
			continue
		s.near_t -= delta
		_place(s)


func _place(s: Speaker) -> void:
	var p: Node = game.get_player(s.id)
	if p == null:
		return
	if s.flat:
		s.node.bus = Sfx.bus("Chat")
		s.node.volume_db = 0.0
		return
	var mouth: Vector3 = p.global_position + Vector3.UP * 0.8
	s.node.global_position = mouth
	if s.near_t <= 0.0: # walls in between, looked at four times a second
		s.near_t = 0.25
		var walls := Sfx.walls_between(game, mouth)
		s.node.bus = Sfx.muffled_bus(walls, "Chat") if walls > 0 else Sfx.bus("Chat")
		s.node.volume_db = -0.6 * PH.OCCLUSION_DB * walls


func _drop(id: int) -> void:
	if speakers.has(id):
		speakers[id].node.queue_free()
		speakers.erase(id)


## The people talking now that we hear well enough to name: [[name, level], ...].
func heard_now() -> Array:
	var out: Array = []
	var now := Time.get_ticks_msec()
	var cam := get_viewport().get_camera_3d()
	for id in speakers:
		var s: Speaker = speakers[id]
		if now - s.last > 350:
			continue
		if not s.flat and cam != null and cam.global_position.distance_to(s.node.global_position) > PH.VOICE_RANGE * 0.7:
			continue # a faint voice is for the ears: no name gives away that somebody is near
		if not s.flat and now - s.began < 1000:
			continue # (1.32.0) nor does a quick whisper: a name only after a second of talking
		out.append([Net.player_name(id), s.level])
	return out


# ------------------------------------------------------------------ 4 bit ADPCM (IMA)

## `state` = [value, step], carried from packet to packet and written into each, so a lost one costs
## only its own 40 ms.
static func encode(s: PackedFloat32Array, state: Array, number: int) -> PackedByteArray:
	var out := PackedByteArray()
	out.resize(HEAD + s.size() / 2)
	var value: int = state[0]
	var at: int = state[1]
	out.encode_s16(0, value)
	out[3] = number & 255
	var low := 0
	for i in s.size():
		var step: int = STEPS[at]
		var diff := int(s[i] * 32767.0) - value
		var code := 0
		if diff < 0:
			code = 8
			diff = -diff
		var add := step >> 3
		if diff >= step:
			code |= 4
			diff -= step
			add += step
		if diff >= step >> 1:
			code |= 2
			diff -= step >> 1
			add += step >> 1
		if diff >= step >> 2:
			code |= 1
			add += step >> 2
		value = clampi(value - add if code & 8 else value + add, -32768, 32767)
		at = clampi(at + TURN[code & 7], 0, 88)
		if i & 1:
			out[HEAD + (i >> 1)] = low | (code << 4)
		else:
			low = code
	out[2] = state[1]
	state[0] = value
	state[1] = at
	return out


static func decode(packet: PackedByteArray) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize((packet.size() - HEAD) * 2)
	var value := packet.decode_s16(0)
	var at := mini(packet[2], 88)
	for i in out.size():
		var b := packet[HEAD + (i >> 1)]
		var code := (b >> 4) if i & 1 else (b & 15)
		var step: int = STEPS[at]
		var add := step >> 3
		if code & 4:
			add += step
		if code & 2:
			add += step >> 1
		if code & 1:
			add += step >> 2
		value = clampi(value - add if code & 8 else value + add, -32768, 32767)
		at = clampi(at + TURN[code & 7], 0, 88)
		out[i] = value / 32768.0
	return out
