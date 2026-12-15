extends SceneTree
## Records the game's own people animations (HunterBody: every pose is worked out in code, there are no clips in the
## GLBs) into people.json + people.bin, so a three.js page can play them back exactly.
##   godot --headless --path <PropHunt repo> -s <this file> -- --out=<folder>
## Per frame: every bone's local position + rotation, then the GunMount, the gun, each moving gun part, the body offset
## and the loose AK magazine. 7 numbers each: px py pz qx qy qz qw. Same axes and units as the GLBs (metres, -Z = forward).

const FPS := 60.0
var out := ""
var data := PackedFloat32Array()
var index := {"fps": FPS, "stride_per_node": 7, "clips": {}, "muzzle": {}}


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
	seed(7)
	_run()


func _run() -> void:
	await process_frame
	index["muzzle"] = {"ak47": _v(Weapons.AK47_MUZZLE), "shotgun": _v(Weapons.SHOTGUN_MUZZLE), "sniper": _v(Weapons.SNIPER_MUZZLE)}
	for who: String in ["hunter_tee", "hunter_tie", "laststand"]:
		for kind: int in ([2] if who == "laststand" else [0, 1]):
			var g: String = ["ak47", "shotgun", "sniper"][kind]
			_clip(who, g + "_idle", kind, 4.0)
			_cycle(who, g + "_walk", kind, 1.4)
			_cycle(who, g + "_jog", kind, 4.5)
			_cycle(who, g + "_run", kind, 8.5)
			_cycle(who, g + "_crouchwalk", kind, 2.0, true)
			_clip(who, g + "_raise", kind, 0.6, func(b: HunterBody, f: int) -> void: if f == 0: b._raise = 0.0, 0.0)
			_clip(who, g + "_look_around", kind, 4.0, Callable(), 0.0, func(t: float) -> float: return sin(t * TAU / 4.0) * 0.9)
			_clip(who, g + "_turn_round", kind, 1.2, Callable(), 0.0, func(t: float) -> float: return PI * smoothstep(0.1, 0.75, t))
			if kind == 0:
				_clip(who, "ak47_burst", 0, 1.0, func(b: HunterBody, f: int) -> void: if f in [6, 13, 20, 27, 34]: b.fired())
				_clip(who, "ak47_reload", 0, PH.AK_RELOAD_TIME + 0.4, func(b: HunterBody, f: int) -> void: if f == 6: b.reload())
				_clip(who, "ak47_throw_grenade", 0, 1.0, func(b: HunterBody, f: int) -> void: if f == 6: b.throw())
			else:
				_clip(who, g + "_fire", kind, 1.6, func(b: HunterBody, f: int) -> void: if f == 6: b.fired())
		_clip(who, "empty_idle", -1, 4.0)
		_cycle(who, "empty_walk", -1, 1.4)
		_cycle(who, "empty_run", -1, 7.0)
		_clip(who, "empty_wave", -1, 2.4, func(b: HunterBody, f: int) -> void: if f == 6: b.wave())
		_clip(who, "empty_cheer", -1, 3.0, func(b: HunterBody, f: int) -> void: b.cheer = f >= 6)
	var f := FileAccess.open(out.path_join("people.bin"), FileAccess.WRITE)
	f.store_buffer(data.to_byte_array())
	f.close()
	var j := FileAccess.open(out.path_join("people.json"), FileAccess.WRITE)
	j.store_string(JSON.stringify(index))
	j.close()
	print("BAKE clips ", index.clips.size(), "  floats ", data.size(), "  MB ", data.size() * 4 / 1048576.0)
	quit()


func _v(v: Vector3) -> Array:
	return [snappedf(v.x, 0.00001), snappedf(v.y, 0.00001), snappedf(v.z, 0.00001)]


func _make(who: String, kind: int) -> HunterBody:
	var b := HunterBody.make(load("res://assets/hunters/%s.glb" % who), kind)
	root.add_child(b)
	b._t = 0.0
	b._raise = 1.0
	for i in 90: # settle
		b.step(1.0 / FPS, Vector3.ZERO, false, 0.0, 0.0, false)
	return b


## A stretch of real time. `tick(body, frame)` triggers things; `yaw_at(seconds)` turns the person (the recorded body
## does not turn by itself: rotate the model by clip.yaw[frame], the feet and the chest already follow that turn).
func _clip(who: String, name: String, kind: int, secs: float, tick := Callable(), vel := 0.0, yaw_at := Callable()) -> void:
	var b := _make(who, kind)
	var c := _begin(b, who, name, kind)
	var yaws := []
	for f in int(round(secs * FPS)):
		if tick.is_valid():
			tick.call(b, f)
		var yaw: float = yaw_at.call(f / FPS) if yaw_at.is_valid() else 0.0
		b.rotation.y = yaw
		b.step(1.0 / FPS, Vector3(0, 0, -vel), false, 0.0, yaw, false)
		_frame(b, c)
		yaws.append(snappedf(yaw, 0.0001))
	c["seconds"] = c.frames / FPS
	if yaw_at.is_valid():
		c["yaw"] = yaws
	b.free()


## Exactly one full stride, so it loops without a seam: 48 frames spread over `seconds`.
func _cycle(who: String, name: String, kind: int, speed: float, crouch := false) -> void:
	var b := _make(who, kind)
	for i in 240:
		b.step(1.0 / FPS, Vector3(0, 0, -speed), false, 0.0, 0.0, crouch)
	var p0 := b._phase
	b.step(0.001, Vector3(0, 0, -speed), false, 0.0, 0.0, crouch)
	var period := 0.001 / fposmod(b._phase - p0, 1.0)
	while true: # start with the phase at zero
		var was := b._phase
		b.step(0.002, Vector3(0, 0, -speed), false, 0.0, 0.0, crouch)
		if b._phase < was:
			break
	var c := _begin(b, who, name, kind)
	var hold := b._t
	for f in 48:
		_frame(b, c)
		b.step(period / 48.0, Vector3(0, 0, -speed), false, 0.0, 0.0, crouch)
		b._t = hold # the slow breathing would not meet itself
	c["loop"] = true
	c["seconds"] = period
	c["speed"] = speed
	b.free()


func _begin(b: HunterBody, who: String, name: String, kind: int) -> Dictionary:
	var bones := []
	for i in b.sk.get_bone_count():
		bones.append(b.sk.get_bone_name(i))
	var parts := []
	if b.gun:
		for n in b.gun.get_children():
			if n is MeshInstance3D or n.get_child_count() > 0:
				parts.append(str(n.name))
	var c := {"who": who, "gun": ["", "ak47", "shotgun", "sniper"][kind + 1], "start": data.size(), "frames": 0,
		"bones": bones, "gun_parts": parts, "mag_in_hand": []}
	index.clips[who + "/" + name] = c
	return c


func _frame(b: HunterBody, c: Dictionary) -> void:
	c.frames += 1
	for i in b.sk.get_bone_count():
		_put(b.sk.get_bone_pose(i))
	_put(b.mount.transform)
	_put(b.gun.transform if b.gun else Transform3D.IDENTITY)
	for n: String in c.gun_parts:
		_put((b.gun.get_node(n) as Node3D).transform)
	var loose: bool = b._loose_mag != null and b._loose_mag.visible
	_put(b._loose_mag.transform if loose else Transform3D.IDENTITY)
	c.mag_in_hand.append(1 if loose else 0)


func _put(t: Transform3D) -> void:
	var q := t.basis.get_rotation_quaternion()
	for v: float in [t.origin.x, t.origin.y, t.origin.z, q.x, q.y, q.z, q.w]:
		data.append(v)
