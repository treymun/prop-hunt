extends SceneTree
## How people walk (1.29.0): contact sheets, film strips and numbers for every direction and speed.
##   godot --headless --path . -s tools/walk_preview.gd [-- --who=tie|tee|laststand]   (numbers only; ends with "walk check: OK" or FAIL)
##   godot --path . --resolution 320x200 --position 4000,4000 -s tools/walk_preview.gd -- --out=C:/dir [--who=tie|tee|laststand]
##       [--sheets=r6,fr9,b3c,...]  12 moments of one stride: from the front, the left side and behind
##       [--strips="r6>l6,0>f6"]    30 pictures a second through a change (world floor marks show any sliding)
##       [--view=front|side|back|top] [--cols=12] [--tile=170x290] [--gun=0|1|2|-1]
## A case is a direction (f, b, l, r or two of them, 0 = standing), a speed in m/s and c for crouched (p: on the belly, 1.35.1); "t120" turns on the spot by 120 degrees.
## Right after the speed: u, d = up and down the stairs (of the House), k = over low things on the floor (a quarter of a metre high).
## More letters at the end: o = looking round all the while, w = a wobbly speed, j = a jump half a second later, n = as the others
## see them (Player._follow_remote: 30 places a second over the net, a little late, glided between), s = that on a PC with 20 pictures a second.

const TICK := 1.0 / 60.0
const CASES := ["f1.4", "l1.4", "r1.6c", "f3", "f6", "f9.5", "b3", "b6", "b9.5", "l3", "l6", "l9.5", "r3", "r6", "r9.5", "fl6", "fr6", "bl6", "br6", "fl9.5", "fr9.5", "bl9.5", "br9.5",
	"f3.3c", "b3.3c", "l3.3c", "r3.3c", "fr3.3c", "bl3.3c", "f6o", "r6o", "l3o", "f6w", "l6w",
	"f3.3u", "f3.6u", "f6u", "f9.5u", "f3.6d", "f6d", "f3.3uc", "b3.6d", "f3.6un", "f6un", "f9.5un", "f3.3ucn", "f3.6dn", "f6dn", "f9.5dn", "f3.3dcn", "r3.6un", "f6us", "f3.6ds", "f3.6kn", "f6kn", "f9.5kn",
	"f3n", "f6n", "f9.5n", "r6n", "l9.5n", "b6n", "f3.3cn", "f6on", "f6s", "f9.5s", "r6s", "r3.3cs"]
const CHANGES := ["0>f6", "0>r6", "0>l6", "f6>0", "r6>0", "l6>0", "r6>l6", "l6>r6", "f6>b6", "b6>f6", "f6>r6", "r6>b6", "b6>l6", "l6>f6", "fr6>bl6", "fl9.5>br9.5",
	"0>t90", "0>t-120", "r3.3c>l3.3c", "0>f3.3c", "f9.5>0", "r3>0", "f9.5>0c", "f9.5>f3.3c", "0n>f6n", "f9.5n>0cn", "f9.5n>b6n", "r6n>l6n", "f9.5s>0cs", "r6s>0s"]
const LIMITS := {
	"spread": 0.8, # m between the ankles, sideways, at 6 m/s and less
	"slide": 0.04, # m a foot slides during one step on the floor
	"sink": 0.01, # m a sole goes into the floor
	"knee": 62.0, # degrees between where a bent knee and its foot point
	"twist": 68.0, # degrees between hips and chest
	"legs": 0.055, # m between the middle lines of the two legs
	"head": 1.135, # m up to the middle of a crouched head: shots at it are tested against a shape of 1.1 m (PropLibrary.human_crouch_shape)
	"gun": 0.0, # times the gun comes down as for sprinting while somebody only walks
	"snap": 0.085, # m a joint's way changes from one 60th of a second to the next, and 0.012 more for each m/s
}

const LETTERS := {"slow": "s", "net": "n", "crouch": "c", "round": "o", "wobbly": "w", "jump": "j", "up": "u", "down": "d", "kerb": "k", "prone": "p", "climb": "m"} # (read from the end, so "f6ucs")
const STAIRS := 0.42 # metres up for each metre on
const KERB := 0.25

var _opt := {}


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		_opt[kv[0]] = kv[1] if kv.size() > 1 else "1"
	_run.call_deferred()


func _run() -> void:
	if not (_opt.has("sheets") or _opt.has("strips")):
		quit(0 if _check() else 1)
		return
	for s in str(_opt.get("sheets", "")).split(",", false):
		await _sheet(s)
	for s in str(_opt.get("strips", "")).split(",", false):
		await _strip(s)
	quit()


func _person(who: String) -> HunterBody:
	var gun := int(_opt.get("gun", "2" if who == "laststand" else "0"))
	var b: HunterBody = PropLibrary.make_laststand_visual() if who == "laststand" else PropLibrary.make_hunter_visual(1 if who == "tee" else 0, gun)
	b.set_gun(gun)
	b.set_process(false)
	b._t = 0.0
	b._blink = 99.0
	return b


## "fr6c" -> {vel: in the person's own axes, crouch, turn}
static func read_case(s: String) -> Dictionary:
	var c := {"vel": Vector3.ZERO, "turn": 0.0}
	for k: String in LETTERS:
		c[k] = s.ends_with(LETTERS[k])
		s = s.trim_suffix(LETTERS[k])
	if s.begins_with("t"):
		c["turn"] = deg_to_rad(float(s.substr(1)))
		return c
	var d := Vector3.ZERO
	while s.length() > 0 and not s[0].is_valid_int():
		d += {"f": Vector3.FORWARD, "b": Vector3.BACK, "l": Vector3.LEFT, "r": Vector3.RIGHT}[s[0]]
		s = s.substr(1)
	c["vel"] = d.normalized() * float(s)
	return c


## One person walking about a flat world; `tick` moves them on by a 60th of a second.
class Walker:
	var b: HunterBody
	var at := Vector3.ZERO
	var yaw := 0.0
	var turn_left := 0.0
	var t := 0
	# over the net: where they really are, the places on their way here, the last one that came, when, and how fast that was
	var real := Vector3.ZERO
	var post := []
	var got := Vector3.ZERO
	var got_at := 0.0
	var got_v := Vector3.ZERO
	var gap := PH.REMOTE_GAP
	var went := Vector3.ZERO
	var jerk := 0.0 # the most it changed from one 60th to the next
	var slope := Vector3.ZERO # of the stairs, in the world
	var kerbs := Vector3.ZERO # the way they go over low things

	func tick(c: Dictionary) -> void:
		var by := clampf(turn_left, -TICK * 7.0, TICK * 7.0) # (a quick look round: 400 degrees a second)
		turn_left -= by
		yaw += by + (TICK * 2.6 if c["round"] else 0.0)
		t += 1
		var vel: Vector3 = c["vel"]
		if c["wobbly"]:
			vel = vel.rotated(Vector3.UP, sin(t * 1.7) * 0.08) * (1.0 + 0.12 * sin(t * 2.3))
		var moved := Basis(Vector3.UP, yaw) * vel * TICK
		if c["up"] or c["down"]:
			slope = moved.normalized() * (STAIRS if c["up"] else -STAIRS)
		if c["kerb"]:
			kerbs = moved.normalized()
		real += Vector3(moved.x, 0, moved.z)
		var before := at
		real.y = floor_at(real)
		b.lie = c["prone"] # (1.35.1, p: on the belly)
		b.climb = c["climb"] # (1.35.2, m: up a ledge, as Gunner.mantling moves them)
		if c["climb"]:
			b.step(TICK, Vector3(0, 2.5, -0.3), true, 0.0, yaw, false)
			return
		if c["net"] or c["slow"]:
			vel = Basis(Vector3.UP, -yaw) * _over_the_net(c["slow"])
			b.step(TICK, vel, absf(vel.y) > HunterBody.CLIMBING and at.y - floor_at(at) > HunterBody.NEAR_FLOOR, 0.0, yaw, c["crouch"]) # (HunterBody.flying)
			return
		at = real
		vel.y = (at.y - before.y) / TICK if slope != Vector3.ZERO else 0.0
		var up := (t % 60) / 28.0 if c["jump"] else 1.0
		if up < 1.0:
			at.y = 1.1 * (1.0 - (2.0 * up - 1.0) * (2.0 * up - 1.0))
			vel.y = (0.5 - up) * 18.8
		b.step(TICK, vel, up < 1.0, 0.0, yaw, c["crouch"])

	func floor_at(p: Vector3) -> float:
		return slope.dot(p) if kerbs == Vector3.ZERO else (KERB if fposmod(kerbs.dot(p), 3.0) < 0.6 else 0.0)

	## What Player._follow_remote makes of it. A slow PC does the sums of three ticks at once, all with the same clock and the same news.
	func _over_the_net(slow: bool) -> Vector3:
		if t % 2 == 0:
			post.append([t + 1 + absi(hash(t)) % 3, real])
		var tick_now := t - t % 3 if slow else t
		var now := tick_now * TICK
		while post.size() > 0 and post[0][0] <= tick_now:
			var step: Vector3 = post[0][1] - got
			if post.size() > 1 and post[1][0] <= tick_now:
				post.pop_front() # (only the newest counts)
				continue
			if step != Vector3.ZERO:
				var dt := now - got_at
				got_v = got_v.lerp(step / maxf(dt, 1.0 / PH.REMOTE_MAX_UPDATE_HZ), 0.6) if dt > 0.0 and dt < 0.25 else Vector3.ZERO
				if dt > 0.0 and dt < 0.25:
					gap = PH.remote_gap(gap, dt)
				got = post[0][1]
				got_at = now
			post.pop_front()
		if now - got_at > 0.25:
			got_v = Vector3.ZERO
		var was := at
		at = at.lerp(got + got_v * PH.remote_glide(now - got_at, gap), 1.0 - exp(-PH.REMOTE_SMOOTHING * TICK))
		jerk = maxf(jerk, (at - was - went).length()) if t > 30 else 0.0
		went = at - was
		return went / TICK

	func world() -> Transform3D:
		return Transform3D(Basis(Vector3.UP, yaw), at)

	func joint(j: int) -> Vector3: # in the person's own axes
		return b._d[j] * b._j[j]


# ------------------------------------------------------------------ numbers

func _check() -> bool:
	var ok := true
	var whos: Array = [_opt["who"]] if _opt.has("who") else ["tie", "tee", "laststand"]
	for who: String in whos:
		print("[PH] --- %s" % who)
		var b := _person(who)
		get_root().add_child(b)
		for part in ["", "_n"]: # (without a window the body does not load them, so nobody would notice)
			if not ResourceLoader.exists("res://assets/hunters/cloth_%s%s.png" % [HunterBody.who(b.mesh), part]):
				print("[PH] their clothes' picture is missing  <-- cloth%s" % part)
				ok = false
		for s: String in CASES:
			ok = _measure(b, s, [read_case(s)]) and ok
		for s: String in CHANGES:
			ok = _measure(b, s, Array(s.split(">")).map(func(x: String) -> Dictionary: return read_case(x))) and ok
		b.free()
	print("[PH] walk check: %s" % ("OK" if ok else "FAIL"))
	return ok


func _measure(b: HunterBody, label: String, legs: Array) -> bool:
	var w := Walker.new()
	w.b = b
	b.step(TICK, Vector3(0, 0, 999), false, 0.0, 0.0, false) # (put somewhere else: starts afresh)
	for i in 90:
		w.tick(legs[0])
	var m := {"spread": 0.0, "slide": 0.0, "sink": 0.0, "knee": 0.0, "twist": 0.0, "legs": 9.0, "snap": 0.0, "head": 0.0, "gun": 0.0}
	var low_was := false
	var fore := 0.0
	var steps := 0
	var touching := 0
	var where := ""
	var was := [] # joints of the last two ticks, in the world
	var held := [null, null] # where each foot's lowest point touched down
	var slid := [0.0, 0.0]
	for i in 30 + 150 * legs.size():
		var now: Dictionary = legs[0] if i < 30 else legs[mini((i - 30) / 150, legs.size() - 1)]
		if i >= 30 and (i - 30) % 150 == 0 and (i - 30) / 150 < legs.size() and legs.size() > 1:
			w.turn_left = now["turn"]
		w.tick(now)
		var pts := PackedVector3Array()
		for j: int in [HunterBody.B.HIPS, HunterBody.B.LLL, HunterBody.B.LLR, HunterBody.B.FL, HunterBody.B.FR, HunterBody.B.HEAD, HunterBody.B.HAL, HunterBody.B.HAR]:
			pts.append(w.joint(j))
		if now["crouch"] and legs.size() == 1:
			m["head"] = maxf(m["head"], (b._d[HunterBody.B.HEAD] * (b._j[HunterBody.B.NECK] + Vector3(0, 0.17, 0))).y)
		if legs.size() == 1 and (now["vel"] as Vector3).length() < 6.5:
			m["gun"] += 1.0 if b._low > 0.12 and not low_was else 0.0
			low_was = b._low > 0.12
		# the ankles, apart in the person's own axes
		var gap := pts[4] - pts[3]
		m["spread"] = maxf(m["spread"], absf(gap.x))
		fore = maxf(fore, absf(gap.z))
		# the trunk
		var hip_yaw := _yaw_of(b._d[HunterBody.B.HIPS].basis)
		m["twist"] = maxf(m["twist"], rad_to_deg(absf(angle_difference(hip_yaw, _yaw_of(b._d[HunterBody.B.CHEST].basis)))))
		# the legs do not go through one another
		var near := 9.0
		for k in 2:
			var a := Geometry3D.get_closest_points_between_segments(pts[1] if k else w.joint(HunterBody.B.ULL), pts[3] if k else pts[1], pts[2] if k else w.joint(HunterBody.B.ULR), pts[4] if k else pts[2])
			near = minf(near, a[0].distance_to(a[1]))
		touching = touching + 1 if near < LIMITS["legs"] else 0
		if legs.size() == 1 or touching > 5: # (in the middle of a sudden turn they may brush past each other)
			m["legs"] = minf(m["legs"], near)
		for s in 2:
			var f: int = HunterBody.B.FL if s == 0 else HunterBody.B.FR
			var hip := w.joint(HunterBody.B.ULL if s == 0 else HunterBody.B.ULR)
			var knee := pts[1 + s]
			var ankle := pts[3 + s]
			# knees bend the way the foot points
			var line := (ankle - hip).normalized()
			var out := knee - hip
			out -= line * out.dot(line)
			var foot := b._d[f].basis * Vector3.FORWARD
			foot.y = 0.0
			out.y = 0.0
			if out.length() > 0.06 and foot.length() > 0.3:
				m["knee"] = maxf(m["knee"], rad_to_deg(out.angle_to(foot)))
			# soles: the lower of toe and heel
			var flat: Basis = b._level[s].inverse()
			var toe: Vector3 = b._d[f] * (b._j[f] + flat * Vector3(0, -b._high[s], -HunterBody.TOE))
			var heel: Vector3 = b._d[f] * (b._j[f] + flat * Vector3(0, -b._high[s], HunterBody.HEEL))
			var low := (toe if toe.y < heel.y else heel)
			var spot := w.world() * low
			var d := low.y if w.slope == Vector3.ZERO else spot.y - w.floor_at(w.world() * (b._foot[s] as Vector3)) # (a shoe lies level on a step)
			m["sink"] = maxf(m["sink"], -d)
			if d < 0.012:
				if held[s] == null:
					held[s] = [spot, toe.y < heel.y]
					steps += 1
					slid[s] = 0.0
				elif held[s][1] != (toe.y < heel.y): # rolled from heel to toe: the touching point changes, that is no slide
					held[s] = [spot, toe.y < heel.y]
				else:
					slid[s] += Vector2(spot.x - held[s][0].x, spot.z - held[s][0].z).length()
					held[s][0] = spot
					m["slide"] = maxf(m["slide"], slid[s])
			else:
				held[s] = null
		# no joint jumps
		if was.size() == 2:
			for k in pts.size():
				var jerk: float = (pts[k] - was[1][k] * 2.0 + was[0][k]).length()
				if jerk > m["snap"]:
					m["snap"] = jerk
					where = "%s at %.2f s, stride %.2f" % [["hips", "left knee", "right knee", "left foot", "right foot", "head", "left hand", "right hand"][k], (i - 30) * TICK, b._phase]
			was.pop_front()
		was.append(pts)
	var net: bool = legs[0]["net"] or legs[0]["slow"]
	var stairs := w.slope + w.kerbs != Vector3.ZERO
	var fast := (legs[0]["vel"] as Vector3).length()
	var bad := []
	for k: String in m:
		var over: bool = m[k] < LIMITS[k] if k == "legs" else m[k] > LIMITS[k]
		if k == "spread" and (legs.size() > 1 or (legs[0]["vel"] as Vector3).length() > 6.5): # (sprinting, or caught by a sudden turn)
			over = m[k] > LIMITS[k] + 0.15
		if stairs and k in ["sink", "slide"]: # (a step up is felt a moment late, and a foot may brush it on its way)
			over = m[k] > LIMITS[k] + (0.03 + fast * 0.006 if k == "sink" else 0.06 + fast * 0.015) + (0.03 if legs[0]["crouch"] else 0.0) + (0.02 if net else 0.0)
		elif stairs and k == "head": # (crouched down the stairs they come up a little, or the leg behind would have no room)
			over = m[k] > LIMITS[k] + 0.065
		elif k == "slide" and (legs.size() > 1 or net): # (from full speed to the other side in a moment)
			over = m[k] > LIMITS[k] + 0.02
		if k == "knee" and net and legs[-1]["crouch"]: # (down on one knee, the other one gives a little)
			over = m[k] > LIMITS[k] + 20.0
		if k == "snap":
			var most: float = LIMITS[k] + fast * 0.012 + (0.035 if stairs else 0.0) # (on stairs the feet have further to go)
			if net:
				most += w.jerk # (the body itself is drawn in jerks)
			if legs.size() > 1: # (a player's speed changes at once, and the feet on the floor stay behind at once)
				most = maxf(most, LIMITS[k] + (legs[1]["vel"] as Vector3).length() * 0.012) + ((legs[0]["vel"] as Vector3) - (legs[1]["vel"] as Vector3)).length() * TICK
			over = m[k] > most
		if over:
			bad.append(k)
	print("[PH] %-12s spread %.2f (fore-aft %.2f)  slide %.3f  sink %.3f  knee %2.0f  twist %2.0f  legs %.3f  snap %.3f (%s)  steps %d%s %s" % [label, m["spread"], fore, m["slide"],
		m["sink"], m["knee"], m["twist"], m["legs"], m["snap"], where, steps, ("  head %.2f" % m["head"] if m["head"] > 0.0 else "") + ("  gun %d" % m["gun"] if m["gun"] > 0.0 else ""),
		"" if bad.is_empty() else "  <-- " + ", ".join(bad)])
	return bad.is_empty()


static func _yaw_of(b: Basis) -> float:
	var f := b * Vector3.FORWARD
	return atan2(-f.x, -f.z)


# ------------------------------------------------------------------ pictures

func _tile() -> Vector2i:
	var t := str(_opt.get("tile", "160x215")).split("x")
	return Vector2i(int(t[0]), int(t[1]))


func _sheet(s: String) -> void:
	var who := str(_opt.get("who", "tie"))
	var w := Walker.new()
	w.b = _person(who)
	var c := read_case(s)
	var cols := int(_opt.get("cols", "12"))
	var views: Array = [str(_opt["view"])] if _opt.has("view") else ["front", "side", "back"]
	var stage := _stage(cols, views.size())
	stage.add_child(w.b)
	w.b.visible = false
	for i in 120:
		w.tick(c)
	var want := 0
	var t := 0
	while want < 12 and t < 900: # twelve moments, spread evenly over one stride
		w.tick(c)
		t += 1
		var p := w.b._phase
		if floori(p * 12.0) == want or (c["vel"] as Vector3).length() < 0.1:
			_place(stage, w, who, want % cols, views, want / cols * views.size())
			want += 1
	await _shoot(stage, "%s/%s_%s.png" % [_opt["out"], who, s])


func _strip(s: String) -> void:
	var who := str(_opt.get("who", "tie"))
	var w := Walker.new()
	w.b = _person(who)
	var legs := Array(s.split(">")).map(func(x: String) -> Dictionary: return read_case(x))
	var cols := int(_opt.get("cols", "12"))
	var count := int(_opt.get("count", "24"))
	var view := str(_opt.get("view", "front"))
	var stage := _stage(cols, ceili(float(count) / cols))
	stage.add_child(w.b)
	w.b.visible = false
	for i in 90 + int(_opt.get("late", "0")):
		w.tick(legs[0])
	for i in count:
		if i == 3 and legs.size() > 1:
			w.turn_left = legs[1]["turn"]
		_place(stage, w, who, i % cols, [view], i / cols)
		for k in 2:
			w.tick(legs[0] if i < 3 else legs[-1])
	await _shoot(stage, "%s/%s_strip_%s_%s.png" % [_opt["out"], who, s.replace(">", "_"), view])


const WIDE := 1.55 # metres one tile shows

func _high() -> float:
	return WIDE * _tile().y / _tile().x


func _stage(cols: int, rows: int) -> SubViewport:
	var v := SubViewport.new()
	v.size = Vector2i(_tile().x * cols, _tile().y * rows)
	v.own_world_3d = true
	v.msaa_3d = Viewport.MSAA_4X
	v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	get_root().add_child(v)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.62, 0.66, 0.7)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.85, 0.9, 1.0)
	env.environment.ambient_light_energy = 0.7
	env.environment.tonemap_mode = Environment.TONE_MAPPER_ACES
	v.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, 28, 0)
	sun.light_energy = 1.5
	v.add_child(sun)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = _high() * rows
	cam.position = Vector3(WIDE * cols * 0.5, -_high() * rows * 0.5, 30.0)
	cam.far = 80.0
	v.add_child(cam)
	cam.current = true
	return v


## The walker as they are now, in column `col`, once for each view (from row `row` on), with marks on the floor of their world.
func _place(stage: SubViewport, w: Walker, who: String, col: int, views: Array, row: int) -> void:
	var even := w.slope == Vector3.ZERO and w.kerbs == Vector3.ZERO
	for k in views.size():
		var holder := Node3D.new()
		stage.add_child(holder)
		holder.position = Vector3(WIDE * (col + 0.5), -_high() * (row + k + 1) + 0.16 + (w.at.y * 0.4 if even else 0.1), 0)
		holder.rotation = {"front": Vector3(0, PI, 0), "side": Vector3(0, PI * 0.5, 0), "back": Vector3.ZERO, "top": Vector3(PI * 0.5, 0, 0)}[views[k]]
		if views[k] == "top":
			holder.position.y += _high() * 0.42
		elif views[k] != "side":
			holder.rotate_object_local(Vector3.RIGHT, 0.14 if views[k] == "front" else 0.0) # (a little from above)
		var b := _person(who)
		holder.add_child(b)
		if w.b.gun_kind >= 0:
			Weapons.work(b.gun, HunterBody.work_curve(w.b._pump))
		b.mirror(w.b)
		var inv := Transform3D(Basis(Vector3.UP, w.yaw), w.at).affine_inverse()
		for x in range(-3, 4):
			for z in range(-3, 4):
				var spot := Vector3(snappedf(w.at.x, 0.5) + x * 0.5, w.at.y * 0.6, snappedf(w.at.z, 0.5) + z * 0.5)
				if not even:
					spot.y = w.floor_at(spot)
				var here := inv * spot
				if Vector2(here.x, here.z).length() > 0.72:
					continue
				var dot := MeshInstance3D.new()
				var box := BoxMesh.new()
				box.size = Vector3(0.07, 0.012, 0.07)
				dot.mesh = box
				var mat := StandardMaterial3D.new()
				mat.albedo_color = Color(0.85, 0.2, 0.15) if posmod(roundi(spot.x * 2.0) + roundi(spot.z * 2.0), 2) == 0 else Color(0.15, 0.3, 0.8)
				dot.material_override = mat
				dot.position = here
				dot.rotation.y = -w.yaw
				holder.add_child(dot)


func _shoot(stage: SubViewport, path: String) -> void:
	for i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	stage.get_texture().get_image().save_png(path)
	print("[PH] wrote ", path)
	stage.queue_free()
	await process_frame
