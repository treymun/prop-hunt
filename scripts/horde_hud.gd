class_name HordeHud
extends RefCounted
## What the fight HUD shows only in the zombie mode (1.30.0): the wave, the big one's health, presents that still work, our points and
## drinks, how the others are, and what it looks like to lie on the floor. FightHud calls it and lends its pens.

static var _cash := 0.0 # drawn, eased
static var _cash_last := 0
static var _jump := 0.0
static var _pops: Array = [] # (1.33.1) [points, age, drift]: the gains and costs flying off the points
const POP_TIME := 0.95
static var _cash_of := 0 # whose points those were
static var _ms := 0
static var _fall := 0.0 # 0..1: the red around the picture
static var intro_at := -1 # (1.33.0) ms when the map's intro starts typing (-1 = none)
const INTRO_CPS := 26.0 # letters a second (the typing sound lasts as long)
static var _breath: AudioStreamPlayer # (1.35.1) Classic: heavy breathing when there is little health left


static func draw(z: Horde, h: FightHud, me: Node) -> void:
	var now := Time.get_ticks_msec()
	var dt := clampf((now - _ms) / 1000.0, 0.0, 0.1)
	_ms = now
	_fall = move_toward(_fall, 1.0 if me.down and me.alive else 0.0, dt * 2.5)
	_breathe(h, me, z.classic() and me.alive and not me.down and me.health < me.max_health * 0.4, dt)
	if _fall > 0.0:
		_red_edge(h, _fall)
	if z.fight.game.phase == PH.Phase.HUNTING:
		_wave(z, h)
	_boons(z, h)
	_others(z, h, me)
	if me.alive:
		_money(h, me, dt, z.wave > 0, z.classic())
		_drinks(h, me, z.classic())
		if not HordePlan.kit(z.fight.game.map_id).is_empty(): # (1.33.0) the maps made for it
			_tally(z, h)
			_quest(z, h, me)
	if intro_at >= 0:
		_intro(z, h)
	if me.down and me.alive:
		_lying(z, h, me)


## (1.35.1) Classic: the breathing comes in when health is low and fades out as it comes back.
static func _breathe(h: FightHud, me: Node, low: bool, dt: float) -> void:
	if _breath == null or not is_instance_valid(_breath):
		if not low:
			return
		_breath = AudioStreamPlayer.new()
		_breath.stream = Sfx.stream("zz_breath_loop")
		_breath.bus = Sfx.bus("Effects")
		_breath.volume_db = -40.0
		h.add_child(_breath)
	var want := lerpf(-6.0, -1.0, clampf(1.0 - float(me.health) / maxf(me.max_health * 0.4, 1.0), 0.0, 1.0)) if low else -40.0
	_breath.volume_db = move_toward(_breath.volume_db, want, dt * (30.0 if low else 18.0))
	if low and not _breath.playing:
		_breath.play()
	elif not low and _breath.playing and _breath.volume_db <= -39.0:
		_breath.stop()


static func _wave(z: Horde, h: FightHud) -> void:
	var mid := h.size.x * 0.5
	var card := Rect2(mid - 130, 16, 260, 62)
	var bare := z.classic() and z.hold == 0 # (1.35.1) Classic: no card at the top, the round is the chalk in the corner
	if bare:
		card.position.y = -40.0 # (only the big one's bar, high up)
	else:
		h.draw_style_box(h._paper, card)
	if bare:
		pass
	elif z.hold > 0: # (1.32.0) at the pickup
		h._text(Vector2(mid, 46), "Hold out!", 27, UiTheme.RED, 0, true, 1)
		h._text(Vector2(mid, 68), "the pickup comes in %d s" % z.hold, 18, UiTheme.RED if z.hold <= 10 else UiTheme.INK_SOFT, 0, false, 1)
	elif z.rest > 0:
		h._text(Vector2(mid, 46), "Round %d" % (z.wave + 1), 27, UiTheme.INK, 0, true, 1)
		h._text(Vector2(mid, 68), ("starts in %d s" if z.way_out == 0 else "or the pickup: %d s") % z.rest, 18, UiTheme.RED if z.rest <= 3 else UiTheme.INK_SOFT, 0, false, 1)
	else:
		h._text(Vector2(mid, 46), "Round %d" % z.wave if not z.frenzy else "Round %d: frenzy" % z.wave, 27, UiTheme.RED if z.boss > 0 or z.frenzy else UiTheme.INK, 0, true, 1)
		h._text(Vector2(mid, 68), "%d left" % z.left, 18, UiTheme.INK_SOFT, 0, false, 1)
	if z.boss > 0:
		var r := Rect2(mid - 210, card.end.y + 26, 420, 14)
		h._text(Vector2(mid, r.position.y - 4), "The big one", 20, UiTheme.PAPER, 6, true, 1)
		h.draw_rect(r.grow(3.0), Color(0.05, 0.04, 0.03, 0.75))
		h.draw_rect(Rect2(r.position, Vector2(r.size.x * z.boss / 100.0, r.size.y)), UiTheme.RED)
		h.draw_rect(Rect2(r.position, Vector2(r.size.x * z.boss / 100.0, 4)), Color(1, 1, 1, 0.22))
		for i in range(1, 10):
			h.draw_line(r.position + Vector2(r.size.x * i / 10.0, 0), r.position + Vector2(r.size.x * i / 10.0, r.size.y), Color(0, 0, 0, 0.35), 1.0)


## The presents that still work, under the round.
static func _boons(z: Horde, h: FightHud) -> void:
	var list := []
	if z.shop.insta > 0:
		list.append(["One shot kills", z.shop.insta])
	if z.shop.twice > 0:
		list.append(["Double points", z.shop.twice])
	if z.shop.sale > 0:
		list.append(["Clearance sale", z.shop.sale])
	if list.is_empty():
		return
	var y := (92.0 if not z.classic() or z.hold > 0 else 36.0) + (44.0 if z.boss > 0 else 0.0)
	var w := 0.0
	for b: Array in list:
		w += h._wide(b[0], 20, true) + 74.0
	var x := h.size.x * 0.5 - w * 0.5
	for b: Array in list:
		var t: int = b[1]
		var wide := h._wide(b[0], 20, true) + 62.0
		var a := 1.0 if t > 5 else 0.65 + 0.35 * sin(Time.get_ticks_msec() * 0.015)
		var r := Rect2(x, y, wide, 32)
		h.draw_rect(r, Color(UiTheme.FLUORO, 0.94 * a))
		h._text(r.position + Vector2(10, 23), b[0], 20, UiTheme.INK, 0, true)
		h._text(Vector2(r.end.x - 9, r.position.y + 23), str(t), 21, UiTheme.RED, 0, true, 2)
		x += wide + 12.0


static func _money(h: FightHud, me: Node, dt: float, on := true, right := false) -> void:
	if me.cash != _cash_last:
		_jump = 1.0
		if _cash_of == me.get_instance_id() and on and absi(me.cash - _cash_last) <= 10000: # (not the jump when a game starts or you join)
			_pops.append([me.cash - _cash_last, 0.0, randf_range(-1.0, 1.0)])
			while _pops.size() > 14:
				_pops.pop_front()
		_cash_last = me.cash
		_cash_of = me.get_instance_id()
	_jump = maxf(_jump - dt * 4.0, 0.0)
	_cash = move_toward(_cash, float(me.cash), maxf(absf(me.cash - _cash) * 8.0, 60.0) * dt)
	var at := Vector2(h.PAD, h.size.y - h.PAD - 56 - (44.0 if not h.game.night else 64.0))
	var t := _thousands(roundi(_cash))
	var px := 42 + roundi(_jump * 4.0)
	if right: # (1.35.1) Classic: over the gun in the lower right, and every gain floats up off it
		_points_right(h, t, px, dt)
		return
	var w := h._text(at + Vector2(4, 26), t, px, UiTheme.FLUORO, 9, true)
	h._text(at + Vector2(w + 13, 25), "points", 19, Color(1, 1, 1, 0.85), 5)
	# (1.33.1) every gain flies off the points on its own, as in the games it follows: out to the right, up or down a little, gone
	var i := 0
	while i < _pops.size():
		var pp: Array = _pops[i]
		pp[1] = float(pp[1]) + dt
		var age: float = pp[1]
		if age > POP_TIME:
			_pops.remove_at(i)
			continue
		var n: int = pp[0]
		var go := age / POP_TIME
		var pos := at + Vector2(w + 84.0 + 120.0 * go, 22.0 + float(pp[2]) * 34.0 * go + (14.0 * go * go if n < 0 else 0.0))
		var ink := Color(1.0, 0.86, 0.25) if n > 0 else Color(0.95, 0.2, 0.15)
		ink.a = 1.0 - smoothstep(0.55, 1.0, go)
		h._text(pos, "%+d" % n, 22 if absi(n) < 100 else 26, ink, 5, true)
		i += 1


static func _points_right(h: FightHud, t: String, px: int, dt: float) -> void:
	var at := Vector2(h.size.x - h.PAD - 10.0, h.size.y - h.PAD - 146.0) # (over the other gun and the grenades)
	var w := h._text(at, t, px, Color(1.0, 0.9, 0.42), 9, true, 2)
	var i := 0
	while i < _pops.size():
		var pp: Array = _pops[i]
		pp[1] = float(pp[1]) + dt
		var age: float = pp[1]
		if age > POP_TIME * 1.15:
			_pops.remove_at(i)
			continue
		var n: int = pp[0]
		var go := age / (POP_TIME * 1.15)
		var pos := at + Vector2(-w * 0.5 - 30.0 + float(pp[2]) * 46.0 * go, -px * 0.9 - 78.0 * go)
		if n < 0: # (a cost sinks a little instead)
			pos = at + Vector2(-w - 18.0, -px * 0.35 + 30.0 * go)
		var ink := Color(1.0, 0.86, 0.25) if n > 0 else Color(0.95, 0.2, 0.15)
		ink.a = 1.0 - smoothstep(0.55, 1.0, go)
		h._text(pos, "%+d" % n, 22 if absi(n) < 100 else 26, ink, 5, true, 1 if n > 0 else 2)
		i += 1


## (1.35.1) Classic: no health number or bar in Zombies; the picture bleeds at the edges as it goes, more the less there is.
static func blood(h: FightHud, k: float, hit: float) -> void:
	var hurt := smoothstep(0.12, 0.92, 1.0 - k)
	if hurt <= 0.0 and hit <= 0.0:
		return
	var s := h.size
	var beat := 1.0 if k > 0.4 else 0.82 + 0.18 * sin(Time.get_ticks_msec() * 0.009)
	var a := clampf(0.78 * hurt * beat + 0.25 * hit, 0.0, 0.92)
	var c := Color(0.42, 0.0, 0.01, a)
	var o := Color(0.42, 0.0, 0.01, 0.0)
	var wx := s.x * (0.07 + 0.2 * hurt)
	var wy := s.y * (0.09 + 0.26 * hurt)
	var outer := [Vector2.ZERO, Vector2(s.x, 0), s, Vector2(0, s.y)]
	var inner := [Vector2(wx, wy), Vector2(s.x - wx, wy), Vector2(s.x - wx, s.y - wy), Vector2(wx, s.y - wy)]
	for i in 4:
		var j := (i + 1) % 4
		h.draw_polygon(PackedVector2Array([outer[i], outer[j], inner[j], inner[i]]), PackedColorArray([c, c, o, o]))
	if hurt > 0.45: # (low: a second, darker band close to the edge)
		var d := Color(0.14, 0.0, 0.0, 0.6 * (hurt - 0.45) / 0.55 * beat)
		var d0 := Color(0.14, 0.0, 0.0, 0.0)
		var nx := wx * 0.45
		var ny := wy * 0.45
		var near := [Vector2(nx, ny), Vector2(s.x - nx, ny), Vector2(s.x - nx, s.y - ny), Vector2(nx, s.y - ny)]
		for i in 4:
			var j := (i + 1) % 4
			h.draw_polygon(PackedVector2Array([outer[i], outer[j], near[j], near[i]]), PackedColorArray([d, d, d0, d0]))


static func _thousands(n: int) -> String:
	var s := str(absi(n))
	var out := ""
	while s.length() > 3:
		out = "," + s.right(3) + out
		s = s.left(s.length() - 3)
	return s + out


## A can for every drink.
static func _drinks(h: FightHud, me: Node, classic := false) -> void:
	var x: float = h.PAD + 284.0
	var y: float = h.size.y - h.PAD - 50.0
	if classic: # (1.35.1) over the round, where the health was
		x = h.PAD + 4.0
		y = h.size.y - h.PAD - 140.0 - (0.0 if not h.game.night else 20.0)
	for i in Perks.COUNT:
		if not Perks.has(me.perks, i):
			continue
		var c: Color = Perks.LIST[i][3]
		var r := Rect2(x, y, 32, 46)
		h.draw_rect(r.grow(2.0), Color(0.05, 0.04, 0.03, 0.8))
		h.draw_rect(r, c)
		h.draw_rect(Rect2(r.position, Vector2(6, r.size.y)), Color(1, 1, 1, 0.28))
		h.draw_rect(Rect2(r.position + Vector2(26, 0), Vector2(6, r.size.y)), Color(0, 0, 0, 0.18))
		h.draw_rect(Rect2(r.position + Vector2(2, -4), Vector2(28, 5)), Color(0.78, 0.78, 0.76))
		h.draw_rect(Rect2(r.position + Vector2(0, 12), Vector2(32, 22)), Color(1.0, 0.97, 0.9))
		_mark(h, i, r.get_center() + Vector2(0, 0), c.darkened(0.25))
		x += 42.0


## What the drink does, as a small drawing: a heart, two arrows, a shoe, two heads, two bullets, a blast.
static func _mark(h: FightHud, which: int, c: Vector2, ink: Color) -> void:
	match which:
		Perks.TOUGH:
			h.draw_circle(c + Vector2(-3.4, -2), 4.2, ink)
			h.draw_circle(c + Vector2(3.4, -2), 4.2, ink)
			h.draw_colored_polygon(PackedVector2Array([c + Vector2(-7.2, 0), c + Vector2(7.2, 0), c + Vector2(0, 8)]), ink)
		Perks.QUICK:
			for k: float in [-5.0, 2.0]:
				h.draw_colored_polygon(PackedVector2Array([c + Vector2(k - 2, -7), c + Vector2(k + 6, 0), c + Vector2(k - 2, 7)]), ink)
		Perks.LEGS:
			h.draw_colored_polygon(PackedVector2Array([c + Vector2(-8, -6), c + Vector2(-2, -6), c + Vector2(1, 0), c + Vector2(9, 2), c + Vector2(9, 6), c + Vector2(-8, 6)]), ink)
		Perks.FRIEND:
			for k: float in [-5.0, 5.0]:
				h.draw_circle(c + Vector2(k, -4), 3.2, ink)
				h.draw_rect(Rect2(c + Vector2(k - 4, 0), Vector2(8, 7)), ink)
		Perks.DOUBLE:
			for k: float in [-4.6, 4.6]:
				h.draw_circle(c + Vector2(k, -3.6), 3.0, ink)
				h.draw_rect(Rect2(c + Vector2(k - 3, -3.6), Vector2(6, 7.6)), ink)
				h.draw_rect(Rect2(c + Vector2(k - 3.6, 5.2), Vector2(7.2, 2.6)), ink)
		Perks.TONIC: # (1.33.0) three guns: three bars
			for k: float in [-6.0, 0.0, 6.0]:
				h.draw_rect(Rect2(c + Vector2(k - 2, -8), Vector2(4, 16)), ink)
		Perks.STATIC: # a bolt
			h.draw_colored_polygon(PackedVector2Array([c + Vector2(2, -10), c + Vector2(-6, 1), c + Vector2(-1, 1), c + Vector2(-3, 10), c + Vector2(6, -2), c + Vector2(1, -2)]), ink)
		Perks.BOOM:
			var star := PackedVector2Array()
			for k in 16:
				star.append(c + Vector2.from_angle(TAU * k / 16.0) * (9.5 if k % 2 == 0 else 4.8))
			h.draw_colored_polygon(star, ink)


static var _seen_wave := 0 # (1.33.1) the wave the tally last showed, and when it turned over
static var _flash_at := -10.0


## (1.33.0) The wave in red chalk over the points: tally marks up to five, then the number, as in the games it follows.
static func _tally(z: Horde, h: FightHud) -> void:
	var n := z.wave # (during the pause it is still the wave just won, flashing, as in the games: it turns over when the next starts)
	if n <= 0:
		return
	var at := Vector2(h.PAD + 6, h.size.y - h.PAD - 56 - (44.0 if not h.game.night else 64.0) - 58.0)
	if z.classic(): # (1.35.1) low in the corner, where the health was
		at = Vector2(h.PAD + 8, h.size.y - h.PAD - 66.0 - (0.0 if not h.game.night else 20.0))
		if bool(z.fight.game.rule("counter")) and z.rest == 0 and z.left > 0:
			h._text(at + Vector2(118, 40), "%d left" % z.left, 20, Color(0.85, 0.8, 0.72, 0.9), 5)
	var ink := Color(0.72, 0.06, 0.04, 0.92) if z.boss == 0 else Color(0.95, 0.12, 0.08)
	var t := Time.get_ticks_msec() * 0.001
	if z.rest == 0 and n != _seen_wave: # (1.33.1) the new wave's mark comes in white hot and cools to chalk red
		_flash_at = t if _seen_wave > 0 else -10.0
		_seen_wave = n
	var f := clampf(1.0 - (t - _flash_at) / 1.8, 0.0, 1.0)
	if z.rest > 0: # (the pause: it pulses white and red)
		ink = ink.lerp(Color(0.95, 0.9, 0.85), 0.5 + 0.5 * sin(t * 4.0))
	elif f > 0.0:
		ink = ink.lerp(Color(1.0, 0.96, 0.9), f * f)
	var glow := Color(1.0, 0.18, 0.08, 0.45 * f)
	if n <= 5:
		for i in mini(n, 4):
			var x := at.x + i * 16.0
			var lean := sin(i * 7.3) * 3.0
			if f > 0.0:
				h.draw_line(Vector2(x + lean, at.y - 4), Vector2(x - lean, at.y + 50.0), glow, 6.0 + 14.0 * f)
			h.draw_line(Vector2(x + lean, at.y), Vector2(x - lean, at.y + 46.0), Color(0, 0, 0, 0.5), 9.0)
			h.draw_line(Vector2(x + lean, at.y), Vector2(x - lean, at.y + 46.0), ink, 6.0)
		if n == 5:
			if f > 0.0:
				h.draw_line(Vector2(at.x - 10, at.y + 35), Vector2(at.x + 62, at.y + 9), glow, 6.0 + 14.0 * f)
			h.draw_line(Vector2(at.x - 8, at.y + 34), Vector2(at.x + 60, at.y + 10), Color(0, 0, 0, 0.5), 9.0)
			h.draw_line(Vector2(at.x - 8, at.y + 34), Vector2(at.x + 60, at.y + 10), ink, 6.0)
	else:
		var size := roundi(58.0 * (1.0 + 0.3 * f))
		if f > 0.0:
			h._text(at + Vector2(-2, 48), str(n), size + 4, glow, 0, true)
		h._text(at + Vector2(0, 46), str(n), size, ink, 8, true)


## (1.33.0) The map's intro, as the games it follows open: its name, then where and when, then a line, typed one letter at a time.
static func _intro(z: Horde, h: FightHud) -> void:
	var lines: Array = HordePlan.kit(z.fight.game.map_id).get("intro", [])
	var t := (Time.get_ticks_msec() - intro_at) / 1000.0
	if lines.is_empty() or z.fight.game.phase != PH.Phase.HUNTING:
		intro_at = -1
		return
	if t < 0.0:
		return
	var total := 0
	for l: Variant in lines:
		total += str(l).length()
	var fade := clampf((t - total / INTRO_CPS - 4.5) / 1.2, 0.0, 1.0)
	if fade >= 1.0:
		intro_at = -1
		return
	var left := int(t * INTRO_CPS)
	var at := Vector2(h.PAD + 10, h.size.y * 0.56)
	for i in lines.size():
		var s := str(lines[i])
		var px := 34 if i == 0 else 21
		var ink := Color(0.93, 0.9, 0.82, 1.0 - fade) if i == 0 else Color(0.8, 0.76, 0.68, 1.0 - fade)
		var shown := s.substr(0, clampi(left, 0, s.length()))
		var w := h._text(at, shown, px, ink, 6 if i == 0 else 5)
		var typing := left >= 0 and (left < s.length() or i == lines.size() - 1)
		if typing and fmod(t, 0.8) < 0.5: # the cursor
			h._text(at + Vector2(w + 2, 0), "_", px, ink, 5)
		left -= s.length()
		if left < 0:
			break
		at.y += px + (14 if i == 0 else 8)


## (1.33.0) What is under way on the map: the buildable's parts, the handbells, the ritual, our shield, the gun on our back.
static func _quest(z: Horde, h: FightHud, me: Node) -> void:
	var q := z.quest
	if q.state.size() < HordeQuest.COUNT:
		return
	var k := q.kit()
	var lines: Array = []
	var parts := q.get_at(HordeQuest.S_PARTS)
	if k.has("build") and parts & 7 != 0 and parts & 8 == 0:
		lines.append(["%s: %d of 3 parts" % [k["build"]["name"], (parts & 1) + (parts >> 1 & 1) + (parts >> 2 & 1)], UiTheme.FLUORO])
	var bells := q.get_at(HordeQuest.S_BELLS)
	if k.has("quest") and q.get_at(HordeQuest.S_STAGE) == 0 and bells != 0:
		lines.append(["%ss: %d of 3" % [str(k["quest"].get("item", "handbell")).capitalize(), (bells & 1) + (bells >> 1 & 1) + (bells >> 2 & 1)], Color(0.95, 0.85, 0.5)])
	if q.get_at(HordeQuest.S_STAGE) == 1:
		lines.append([str(k["quest"].get("hold_hud", "Hold the belltower: %d s")) % q.get_at(HordeQuest.S_HOLD), UiTheme.RED])
	if q.get_at(HordeQuest.S_LOCKDOWN) > 0: # (Metro)
		lines.append(["LOCKDOWN: %d s" % q.get_at(HordeQuest.S_LOCKDOWN), Color(1.0, 0.62, 0.1)])
	if k.has("build") and q.get_at(HordeQuest.S_TURRET) > 0:
		lines.append(["%s: %d s" % [k["build"]["name"], q.get_at(HordeQuest.S_TURRET)], UiTheme.FLUORO])
	if k.has("build") and q.get_at(HordeQuest.S_TURRET_BY) == me.peer_id:
		lines.append(["Carrying the %s  [%s to set it down]" % [k["build"]["name"], Net.key_text("use")], UiTheme.FLUORO])
	var fq: Dictionary = k.get("forge_quest", {})
	if not fq.is_empty() and str(fq.get("kind", "lanterns")) == "lanterns" and not q.lanterns_full():
		var lit := 0
		for i in (fq["at"] as Array).size():
			lit += int(q.get_at(HordeQuest.S_SOUL + i) >= int(fq["kills"]))
		if lit > 0 or q.get_at(HordeQuest.S_SOUL) + q.get_at(HordeQuest.S_SOUL + 1) + q.get_at(HordeQuest.S_SOUL + 2) > 0:
			lines.append(["Soul Lanterns: %d of %d burn" % [lit, (fq["at"] as Array).size()], Color(0.55, 1.0, 0.75)])
	var third := int(me.get_meta("third", -1))
	if third >= 0:
		lines.append(["On your back: %s  [%s]" % [Arsenal.gun_name(third), Net.key_text("weapon_2")], Color(0.95, 0.62, 0.8)])
	var shield := q.shield_of(me)
	if lines.is_empty() and shield <= 0:
		return
	var x := h.size.x - h.PAD - 8.0
	var y := 236.0
	for l: Array in lines:
		h._text(Vector2(x, y), l[0], 19, l[1], 6, true, 2)
		y += 26.0
	if shield > 0:
		var r := Rect2(x - 200.0, y - 4.0, 200.0, 10.0)
		h._text(Vector2(x, y - 8.0), "Shield", 17, Color(0.85, 0.85, 0.9), 5, true, 2)
		r.position.y += 4.0
		h.draw_rect(r.grow(2.0), Color(0.05, 0.04, 0.03, 0.75))
		h.draw_rect(Rect2(r.position, Vector2(r.size.x * clampf(float(shield) / HordeQuest.SHIELD_HP, 0.0, 1.0), r.size.y)), Color(0.75, 0.78, 0.82))


## How much of the lower left is taken (the chat goes above it).
static func corner(z: Horde, game: Node) -> float:
	return FightHud.PAD + 56.0 + (90.0 if not game.night else 110.0) + _rows(z._folks().size() - 1) * 34.0 + 14.0


## (1.32.0) 5 to 8 friends: the others stand in two columns, not halfway up the screen.
static func _rows(others: int) -> int:
	return maxi(others, 0) if others <= 3 else ceili(others / 2.0)


## The others: how they are and what they have.
static func _others(z: Horde, h: FightHud, me: Node) -> void:
	var list: Array = z._folks().filter(func(p: Node) -> bool: return p != me)
	if list.is_empty():
		return
	list.sort_custom(func(a: Node, b: Node) -> bool: return a.score > b.score)
	var top: float = h.size.y - corner(z, h.game) + 14.0
	var two := list.size() > 3
	for n in list.size():
		var p: Node = list[n]
		var y := top + (n / 2 if two else n) * 34.0
		var r := Rect2(h.PAD + (258.0 if two and n % 2 == 1 else 0.0), y, 250, 29)
		h.draw_rect(r, Color(0.07, 0.06, 0.05, 0.55))
		var bar := Rect2(r.position + Vector2(0, 25), Vector2(r.size.x, 4))
		var how := ""
		var c: Color = h._ink_of(p).lightened(0.35)
		if not p.alive:
			how = "next round"
			c = Color(0.7, 0.68, 0.65, 0.8)
		elif p.down:
			how = "down"
			for i in range(0, z.laid.size(), 4):
				if z.laid[i] == p.peer_id:
					how = "down, %d s" % z.laid[i + 1] if z.laid[i + 3] == 0 else "getting up"
					h.draw_rect(Rect2(bar.position, Vector2(bar.size.x * (z.laid[i + 1] / float(z.fight.game.rule("bleed")) if z.laid[i + 3] == 0 else z.laid[i + 2] / 100.0), 4)), UiTheme.RED if z.laid[i + 3] == 0 else UiTheme.FLUORO)
			c = Color(1.0, 0.45, 0.35)
		else:
			how = _thousands(p.cash)
			h.draw_rect(Rect2(bar.position, Vector2(bar.size.x * clampf(float(p.health) / maxf(p.max_health, 1.0), 0.0, 1.0), 4)), UiTheme.GREEN.lightened(0.2))
		h._text(r.position + Vector2(9, 20), str(p.display_name).left(16), 18, c)
		h._text(Vector2(r.end.x - 8, r.position.y + 20), how, 17, Color(1, 1, 1, 0.9) if p.alive and not p.down else c, 0, false, 2)


static func _red_edge(h: FightHud, k: float) -> void:
	var s := h.size
	var beat := 0.8 + 0.2 * sin(Time.get_ticks_msec() * 0.006)
	var c := Color(0.45, 0.02, 0.02, 0.72 * k * beat)
	var o := Color(0.45, 0.02, 0.02, 0.0)
	var a := s.x * 0.22
	var b := s.y * 0.30
	var outer := [Vector2.ZERO, Vector2(s.x, 0), s, Vector2(0, s.y)]
	var inner := [Vector2(a, b), Vector2(s.x - a, b), Vector2(s.x - a, s.y - b), Vector2(a, s.y - b)]
	for i in 4:
		var j := (i + 1) % 4
		h.draw_polygon(PackedVector2Array([outer[i], outer[j], inner[j], inner[i]]), PackedColorArray([c, c, o, o]))


static func _lying(z: Horde, h: FightHud, me: Node) -> void:
	var left := 0
	var share := 0.0
	var by := 0
	for i in range(0, z.laid.size(), 4):
		if z.laid[i] == me.peer_id:
			left = z.laid[i + 1]
			share = z.laid[i + 2] / 100.0
			by = z.laid[i + 3]
	var c := Vector2(h.size.x * 0.5, h.size.y * 0.27)
	h._text(c, "You are down", 50, UiTheme.PAPER, 10, true, 1)
	if by != 0:
		var who: Node = z.fight.game.get_player(by)
		h._text(c + Vector2(0, 34), "You are getting up" if by == me.peer_id else "%s is getting you up" % (who.display_name if who != null else "Somebody"), 24, UiTheme.FLUORO, 7, true, 1)
		var r := Rect2(c.x - 130, c.y + 50, 260, 14)
		h.draw_rect(r.grow(2.0), Color(0, 0, 0, 0.6))
		h.draw_rect(Rect2(r.position, Vector2(r.size.x * share, r.size.y)), UiTheme.FLUORO)
		return
	var alone: bool = z._folks().size() <= 1
	h._text(c + Vector2(0, 34), "Hold on. A friend can get you up" if not alone and not z.standing().is_empty() else "Nobody can help you now", 23, Color(1, 0.95, 0.9), 7, false, 1)
	var at := c + Vector2(0, 84)
	h.draw_arc(at, 30, 0, TAU, 44, Color(0, 0, 0, 0.55), 9.0, true)
	h.draw_arc(at, 30, -PI * 0.5, -PI * 0.5 + TAU * clampf(left / float(z.fight.game.rule("bleed")), 0.0, 1.0), 44, UiTheme.RED, 6.0, true)
	h._text(at + Vector2(0, 11), str(left), 30, UiTheme.PAPER, 6, true, 1)


## It is over for us, for now.
static func draw_gone(h: FightHud, c: Vector2) -> void:
	var r := Rect2(c.x - 210, c.y - 4, 420, 92)
	h.draw_style_box(h._paper, r)
	h._text(Vector2(c.x, r.position.y + 42), "You bled out", 36, UiTheme.RED, 0, true, 1)
	h._text(Vector2(c.x, r.position.y + 72), "You come back when this round is beaten", 21, UiTheme.INK_SOFT, 0, false, 1)
