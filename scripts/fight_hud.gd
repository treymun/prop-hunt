class_name FightHud
extends Control
## What one sees in the shooter modes (1.30.0): the score on a card at the top, who got whom, health and gun in the corners,
## praise under the crosshair, the way back after going down, the guns to choose from, signs for the places that matter.
## Drawn every frame in one go (no nodes); the prop hunt panels of hud.gd are off meanwhile. A child of the HUD.

const PAD := 24.0
const FEED_TIME := 6.5
const FEED_MOST := 6
const MEDAL_TIME := 1.9
const INK_LINE := 7
const FEED_LINE := -99 # (a row of the kill list that is only a line)

var game: Node
var hud: CanvasLayer

var _rows: Array = [] # the kill list: [killer, their side, gun, head, victim, their side, ours, ms]
var _medals: Array = [] # [text, points, age]
var _sum := 0 # points gained in one go
var _banner := ["", Color.WHITE, 99.0]
var _round := ["", "", Color.WHITE, 99.0] # Bomb: who won the round and how
var _end := ["", "", Color.WHITE, 99.0] # VICTORY and the line under it
var _by := ["", Color.WHITE, -1, false] # who got us: name, side, gun, head
var _dead_t := 0.0
var _hp := 100.0 # drawn, eased
var _hp_hit := 0.0
var _red := 0
var _blue := 0
var _bump := [0.0, 0.0] # the scores jump when they change
var _last_count := -1
var _sec_said := -1
var _ammo_jolt := 0.0
var _mag := -1
var _show := 0.0 # fades in
var _paper: StyleBox
var _tape: StyleBox
var _dymo: StyleBox
var _red_box: StyleBox
var _pics: Array[Texture2D] = []
var _outlines: Array[Texture2D] = []
var _nade: Texture2D
var _arrows := {}
var _placed: PackedVector2Array = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	_paper = UiTheme.card("paper", true)
	_tape = UiTheme.tape_box()
	_dymo = UiTheme.dymo_box()
	_red_box = UiTheme.dymo_box(10, 3, UiTheme.RED)
	for i in Arsenal.COUNT:
		_pics.append(load("res://assets/art/gun_%d.png" % i))
		_outlines.append(load("res://assets/art/gun_%d_w.png" % i))
	_nade = load("res://assets/art/gun_g_w.png")
	var corner := StreakMap.new() # (1.34.0) the map in the corner
	corner.name = "Map"
	corner.game = game
	add_child(corner)


# ------------------------------------------------------------------ what happened

## We hit somebody: 0 hit, 1 the head, 2 that was it, 3 by the head.
func mark(kind: int) -> void:
	hud._cross.hit(["hit", "head", "kill", "kill"][kind])


func medal(words: String, points: int) -> void:
	_sum = points + (_sum if not _medals.is_empty() and float(_medals[-1][2]) < 1.2 else 0)
	var list := words.split("\n", false)
	for w in list:
		_medals.append([w, 0, 0.0])
	if list.is_empty():
		_medals.append(["", 0, 0.0])
	_medals[-1][1] = _sum
	while _medals.size() > 5:
		_medals.pop_front()


func slain(by: Node, v: Node, gun: int, head: bool) -> void:
	var me: Node = game.local_player()
	var ours: bool = me != null and (v == me or by == me)
	var self_made: bool = by == null or by == v
	_rows.append(["" if self_made else by.display_name, Color.WHITE if self_made else _ink_of(by), gun, head, v.display_name, _ink_of(v), ours, Time.get_ticks_msec()])
	while _rows.size() > FEED_MOST:
		_rows.pop_front()
	if v == me:
		_by = ["" if self_made else by.display_name, Color.WHITE if self_made else _ink_of(by), gun, head]
		_dead_t = 0.0


## (1.34.0) A line of its own in the kill list (a streak called in).
func feed_line(text: String, color: Color) -> void:
	_rows.append(["", color, FEED_LINE, false, text, color, false, Time.get_ticks_msec()])
	while _rows.size() > FEED_MOST:
		_rows.pop_front()


func banner(line: String, color: Color) -> void:
	_banner = [line, color, 0.0]
	print("[PH] %s: banner: %s" % [Net.local_name, line])


## The fight is over, for this screen.
func ended(title: String, line: String, color: Color) -> void:
	_end = [title, line, color, 0.0]


func showing_end() -> bool:
	return float(_end[3]) < 3.0


## The colour somebody is written in: a side, or their shirt in Free for All (kept as an html string).
func _ink_of(p: Node) -> Color:
	if game.fight.teams() and p.side > 0:
		return PH.SIDE_COLORS[p.side]
	return game.fight.shirt(p).lightened(0.08)


# ------------------------------------------------------------------ every frame

## Does the announcer say how long is left? (Bomb has short rounds, the zombies no clock.)
func calls_time() -> bool:
	return not game.gunning() or (game.fight.mode != PH.Mode.BOMB and game.fight.mode != PH.Mode.ZOMBIES)


func update(delta: float, me: Node, covered: bool) -> void:
	visible = game.gunning() and not covered
	if not game.gunning():
		_rows.clear()
		_medals.clear()
		_banner[2] = 99.0
		_round[3] = 99.0
		_end[3] = 99.0
		_red = 0
		_blue = 0
		_show = 0.0
		_last_count = -1
		return
	_show = minf(_show + delta * 3.0, 1.0)
	for m: Array in _medals:
		m[2] = float(m[2]) + delta
	while not _medals.is_empty() and float(_medals[0][2]) > MEDAL_TIME:
		_medals.pop_front()
	_banner[2] = float(_banner[2]) + delta
	_end[3] = float(_end[3]) + delta
	_round[3] = float(_round[3]) + delta
	_dead_t = _dead_t + delta if not me.alive else 0.0
	if me.alive:
		if float(me.health) < _hp - 1.0:
			_hp_hit = 1.0
		_hp = move_toward(_hp, float(me.health), delta * 160.0)
	else:
		_hp = 100.0
	_hp_hit = maxf(_hp_hit - delta * 3.0, 0.0)
	var f: Firefight = game.fight
	if f.red != _red:
		_bump[0] = 1.0
		_red = f.red
	if f.blue != _blue:
		_bump[1] = 1.0
		_blue = f.blue
	for i in 2:
		_bump[i] = maxf(float(_bump[i]) - delta * 2.5, 0.0)
	_ammo_jolt = maxf(_ammo_jolt - delta * 9.0, 0.0)
	var eyes: Node = me
	var mag: int = eyes.rounds_left()
	if mag < _mag:
		_ammo_jolt = 1.0
	_mag = mag
	if game.phase == PH.Phase.HIDING and not covered:
		var n := ceili(game.time_left)
		if n != _last_count and n >= 1 and n <= 3:
			Sfx.play_ui(self, "tick", -3.0)
		_last_count = n
	if visible:
		queue_redraw()


# ------------------------------------------------------------------ drawing helpers

func _text(at: Vector2, t: String, px: int, c: Color, outline := 0, marker := false, align := 0) -> float:
	var f: Font = UiTheme.marker() if marker else UiTheme.body()
	var w := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	if align == 1:
		at.x -= w * 0.5
	elif align == 2:
		at.x -= w
	at = at.round()
	if outline > 0:
		draw_string_outline(f, at, t, HORIZONTAL_ALIGNMENT_LEFT, -1, px, outline, Color(0.06, 0.05, 0.04, 0.85 * c.a))
	draw_string(f, at, t, HORIZONTAL_ALIGNMENT_LEFT, -1, px, c)
	return w


func _wide(t: String, px: int, marker := false) -> float:
	return (UiTheme.marker() if marker else UiTheme.body()).get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x


## A patch coloured in with a broad marker (its edges are not quite straight).
func _patch(r: Rect2, c: Color, salt := 0) -> void:
	var rng := 0.6 + 0.4 * sin(salt * 12.9)
	var pts := PackedVector2Array([r.position + Vector2(0, 1.5 * rng), r.position + Vector2(r.size.x * 0.5, -0.8), r.position + Vector2(r.size.x, 1.0),
		r.end + Vector2(1.2, 0), r.position + Vector2(r.size.x * 0.55, r.size.y + 0.9), r.position + Vector2(-0.8, r.size.y - 0.5)])
	draw_colored_polygon(pts, c)
	for i in 4: # the strokes
		var y := r.position.y + r.size.y * (i + 0.5) / 4.0
		draw_line(Vector2(r.position.x + 2, y), Vector2(r.end.x - 2, y + 0.6), Color(0, 0, 0, 0.045), 2.0)


func _pic(tex: Texture2D, box: Rect2, c := Color.WHITE, flip := false) -> void:
	if tex == null:
		return
	var k := minf(box.size.x / tex.get_width(), box.size.y / tex.get_height())
	var s := Vector2(tex.get_width(), tex.get_height()) * k
	var r := Rect2(box.get_center() - s * 0.5, s)
	if flip:
		r = Rect2(r.position, Vector2(-r.size.x, r.size.y))
	draw_texture_rect(tex, r, false, c)


func _key(at: Vector2, t: String, px := 16) -> float:
	var w := _wide(t.to_upper(), px) + 14.0
	draw_style_box(_dymo, Rect2(at, Vector2(w, px + 9.0)))
	_text(at + Vector2(7, px + 2.0), t.to_upper(), px, UiTheme.PAPER)
	return w


# ------------------------------------------------------------------ the picture

func _draw() -> void:
	var me: Node = game.local_player()
	if me == null:
		return
	var f: Firefight = game.fight
	var phase: int = game.phase
	if phase == PH.Phase.MATCH_OVER:
		if showing_end():
			_draw_end()
		return
	if phase != PH.Phase.ROUND_OVER and not (f.mode == PH.Mode.BOMB and f.bomb.pause) and not game.hud.covered(): # (1.32.0: not over the banners)
		_draw_signs(me, f)
	f.streaks.draw_pilot(self, me) # (1.34.0) steering a Sky Rocket
	if f.mode == PH.Mode.ZOMBIES:
		f.horde.draw_top(self, me)
	else:
		_draw_score(me, f)
	_draw_feed()
	if me.alive:
		_draw_health(me)
		_draw_gun(me, f)
	if phase == PH.Phase.HUNTING and f.streaks.on():
		if not (f.choosing(me) and _dead_t > 0.5): # (1.37.0: the class or gun cards lie over that corner while you are out)
			f.streaks.draw_cards(self, me) # (1.34.0) the score streaks
		f.streaks.draw_banner(self, me)
	_draw_medals()
	_draw_banner()
	_draw_round()
	if phase == PH.Phase.HIDING:
		_draw_count(me, f)
	elif not me.alive and me.team == PH.Team.HUNTER:
		_draw_dead(me, f)
	if f.choosing(me) and (phase == PH.Phase.HIDING or _dead_t > 0.5):
		_draw_choice(me)
	var ask: Array = f.prompt(me)
	if not ask.is_empty():
		_draw_prompt(ask)


func _draw_score(me: Node, f: Firefight) -> void:
	var mid := size.x * 0.5
	var t := ceili(maxf(game.time_left, 0.0))
	var clock := "%d:%02d" % [floori(t / 60.0), t % 60]
	var hot: bool = game.phase == PH.Phase.HUNTING and t <= 30
	var info: Array = f.clock(me) # a mode may say something else there: [text, red]
	if not info.is_empty():
		clock = info[0]
		hot = info[1]
	var card := Rect2(mid - 176, 16, 352, 62)
	draw_style_box(_paper, card)
	_text(Vector2(mid, 58), clock, 34, UiTheme.RED if hot else UiTheme.INK, 0, true, 1)
	if f.teams():
		for s: int in [PH.RED, PH.BLUE]:
			var left := s == PH.RED
			var n := f.red if left else f.blue
			var b: float = _bump[0 if left else 1]
			var r := Rect2(mid - 168 if left else mid + 72, 24, 96, 46)
			_patch(r, PH.SIDE_COLORS[s], s)
			_text(r.get_center() + Vector2(0, 14.0 - b * 3.0), str(n), 36 + roundi(b * 8.0), Color.WHITE, 0, true, 1)
			if me.side == s: # ours
				draw_rect(r.grow(3.0), UiTheme.FLUORO, false, 3.0)
			var room := Rect2(r.position.x, card.end.y + 7, r.size.x, 5)
			if f.mode != PH.Mode.BOMB:
				draw_rect(room, Color(0, 0, 0, 0.4))
			if f.mode == PH.Mode.BOMB: # who is still standing: one figure each
				_draw_pips(room, s, left)
				continue
			var share := clampf(float(n) / maxf(f.goal, 1), 0.0, 1.0)
			draw_rect(Rect2(room.position if left else Vector2(room.end.x - room.size.x * share, room.position.y), Vector2(room.size.x * share, 5)), PH.SIDE_COLORS[s].lightened(0.15))
	else:
		var best := f.leader()
		var rival := best if best != null and best != me else f.leader(me)
		for side: Array in [[me, mid - 168], [rival, mid + 72]]:
			var p: Node = side[0]
			if p == null or p.team != PH.Team.HUNTER:
				continue
			var r := Rect2(side[1], 24, 96, 46)
			_patch(r, _ink_of(p), 1)
			_text(r.get_center() + Vector2(0, 4), str(p.finds), 28, Color.WHITE, 0, true, 1)
			_text(r.get_center() + Vector2(0, 19), ("You" if p == me else str(p.display_name).left(11)), 15, Color(1, 1, 1, 0.92), 0, false, 1)
			if p == best and p.finds > 0: # in front
				draw_rect(r.grow(3.0), UiTheme.FLUORO, false, 3.0)
	var line: String = f.goal_line(me)
	if line != "":
		_text(Vector2(mid, card.end.y + 20), line, 17, Color(1, 0.98, 0.92, 0.95), 5, false, 1)


func _draw_pips(under: Rect2, side: int, left: bool) -> void:
	var x := under.position.x + 8.0 if left else under.end.x - 8.0
	for p in game.all_players():
		if p.side != side or p.team != PH.Team.HUNTER:
			continue
		var c: Color = PH.SIDE_COLORS[side].lightened(0.25) if p.alive else Color(0.2, 0.19, 0.18, 0.75)
		var at := Vector2(x, under.position.y + 7.0)
		for o: Array in [[1.8, Color(0, 0, 0, 0.6)], [0.0, c]]:
			draw_circle(at, 4.0 + o[0], o[1])
			draw_rect(Rect2(at + Vector2(-5.5 - o[0], 5.5 - o[0] * 0.5), Vector2(11.0 + o[0] * 2.0, 7.0 + o[0] * 1.5)), o[1])
		x += 16.0 if left else -16.0


func _draw_feed() -> void:
	var now := Time.get_ticks_msec()
	var y := PAD
	for i in range(_rows.size() - 1, -1, -1):
		var r: Array = _rows[i]
		var age := (now - int(r[7])) / 1000.0
		if age > FEED_TIME:
			continue
		var a := clampf((FEED_TIME - age) / 0.7, 0.0, 1.0)
		var come := 1.0 - pow(1.0 - clampf(age / 0.18, 0.0, 1.0), 3.0)
		var px := 19
		var gun := int(r[2])
		var icon := 62.0 if gun >= 0 else (30.0 if gun != FEED_LINE else -7.0)
		var how := "" if gun >= 0 or gun == Firefight.BY_GRENADE or gun == FEED_LINE else Firefight.how_text(gun)
		var st := Streaks.BY - gun if gun <= Streaks.BY and gun > Streaks.BY - Streaks.COUNT else -1 # (1.34.0) a streak's kill: its icon too
		if how != "":
			icon = _wide(how, 16) + (30.0 if st >= 0 else 0.0)
		var a_w := _wide(r[0], px) if r[0] != "" else 0.0
		var v_w := _wide(r[4], px)
		var head := 24.0 if r[3] else 0.0
		var w := a_w + icon + v_w + head + 26.0 + (10.0 if r[0] != "" else 0.0)
		var box := Rect2(size.x - PAD + 6.0 - w * come, y, w, 29)
		draw_rect(box, Color(0.07, 0.06, 0.05, 0.62 * a))
		if r[6]:
			draw_rect(box, Color(UiTheme.FLUORO, 0.9 * a), false, 2.0)
		var x := box.position.x + 10.0
		var base := y + 21.0
		if r[0] != "":
			x += _text(Vector2(x, base), r[0], px, Color((r[1] as Color).lightened(0.35), a)) + 9.0
		if gun >= 0:
			_pic(_outlines[gun], Rect2(x, y + 5, icon, 19), Color(1, 1, 1, a), true)
		elif gun == Firefight.BY_GRENADE:
			_pic(_nade, Rect2(x, y + 4, icon, 21), Color(1, 1, 1, a))
		elif st >= 0:
			var tex := StreakLook.icon_tex(st, true)
			if tex != null:
				draw_texture_rect(tex, Rect2(x, y + 3, 24, 24), false, Color(Streaks.COLORS[st].lightened(0.35), a))
			_text(Vector2(x + 30, base - 1), how, 16, Color(1, 1, 1, 0.8 * a))
		else:
			_text(Vector2(x, base - 1), how, 16, Color(1, 1, 1, 0.8 * a))
		x += icon + 7.0
		if r[3]: # the head: a small target
			var c := Vector2(x + 8, y + 14.5)
			draw_arc(c, 7.0, 0, TAU, 20, Color(1.0, 0.82, 0.25, a), 2.0, true)
			draw_circle(c, 2.4, Color(1.0, 0.82, 0.25, a))
			x += head
		_text(Vector2(x, base), r[4], px, Color((r[5] as Color).lightened(0.35), a))
		y += 33.0 * come


func feed_height() -> float:
	var now := Time.get_ticks_msec()
	return _rows.filter(func(r: Array) -> bool: return now - int(r[7]) < int(FEED_TIME * 1000.0)).size() * 33.0


func _draw_health(me: Node) -> void:
	if game.fight.mode == PH.Mode.ZOMBIES and game.fight.horde.classic(): # (1.35.1) no number, no bar: the picture bleeds
		if not me.down: # (down has a red of its own)
			HordeHud.blood(self, clampf(_hp / maxf(float(me.max_health), 1.0), 0.0, 1.0), _hp_hit)
		if game.night:
			var on: bool = me.flashlight_on and not me.flashlight_depleted
			_text(Vector2(PAD + 4, size.y - PAD - 6), "[%s] flashlight%s" % [Net.key_text("flashlight"), " ON" if on else ""], 16, Color(1.0, 0.86, 0.2, 0.95) if on else Color(1, 1, 1, 0.7), 4)
		return
	var r := Rect2(PAD, size.y - PAD - 56, 268, 56)
	var most := maxf(float(me.max_health), 1.0)
	var k := clampf(_hp / most, 0.0, 1.0)
	var low := k < 0.35
	var shake := Vector2(randf_range(-2, 2), randf_range(-2, 2)) * _hp_hit if _hp_hit > 0.3 else Vector2.ZERO
	r.position += shake
	draw_style_box(_paper, r)
	var c := UiTheme.RED if low else UiTheme.INK
	_text(r.position + Vector2(44, 39), str(maxi(roundi(_hp), 0)), 34, c, 0, true, 1)
	var bar := Rect2(r.position + Vector2(86, 19), Vector2(166, 18))
	draw_rect(bar.grow(2.0), UiTheme.INK)
	draw_rect(bar, Color(0.82, 0.78, 0.69))
	var fill := Rect2(bar.position, Vector2(bar.size.x * k, bar.size.y))
	draw_rect(fill, UiTheme.RED if low else UiTheme.GREEN)
	draw_rect(Rect2(fill.position, Vector2(fill.size.x, 5)), Color(1, 1, 1, 0.22))
	for i in range(1, 4):
		draw_line(bar.position + Vector2(bar.size.x * i / 4.0, 0), bar.position + Vector2(bar.size.x * i / 4.0, bar.size.y), Color(UiTheme.INK, 0.35), 1.0)
	if me.shielded: # nobody can hurt you yet
		draw_rect(bar.grow(5.0), Color(UiTheme.FLUORO, 0.6 + 0.4 * sin(Time.get_ticks_msec() * 0.012)), false, 3.0)
	if me.health < me.max_health and _by_medic(me): # (1.32.0) a medic's healing shows: a warm cross by the bar
		var pulse := 0.65 + 0.35 * sin(Time.get_ticks_msec() * 0.006)
		var at := bar.position + Vector2(bar.size.x + 16.0, bar.size.y * 0.5)
		draw_rect(Rect2(at - Vector2(9, 3), Vector2(18, 6)), Color(1.0, 0.55, 0.35, pulse))
		draw_rect(Rect2(at - Vector2(3, 9), Vector2(6, 18)), Color(1.0, 0.55, 0.35, pulse))
	if game.night: # (1.32.0) it says when the light is on
		var lit: bool = me.flashlight_on and not me.flashlight_depleted
		_text(r.position + Vector2(4, -10), "[%s] flashlight%s" % [Net.key_text("flashlight"), " ON" if lit else ""], 16, Color(1.0, 0.86, 0.2, 0.95) if lit else Color(1, 1, 1, 0.7), 4)


func _by_medic(me: Node) -> bool:
	if me.role == Loadouts.MEDIC:
		return true
	for q in game.all_players():
		if q != me and q.role == Loadouts.MEDIC and q.alive and not q.down and q.side == me.side and me.side > 0 \
				and q.global_position.distance_squared_to(me.global_position) < Loadouts.MEDIC_REACH * Loadouts.MEDIC_REACH:
			return true
	return false


func _draw_gun(me: Node, f: Firefight) -> void:
	var gun: int = me.weapon
	if me.slot_of(gun) < 0:
		return
	var r := Rect2(size.x - PAD - 318, size.y - PAD - 92, 318, 92)
	draw_style_box(_paper, r)
	_pic(_pics[gun], Rect2(r.position + Vector2(10, 10), Vector2(150, 50)), Color.WHITE, true)
	_text(r.position + Vector2(14, 82), Arsenal.forged_name(gun) if me.is_better(gun) else Arsenal.gun_name(gun), 19, UiTheme.ORANGE if me.is_better(gun) else UiTheme.INK_SOFT)
	var mag: int = me.rounds_left()
	var full: int = me.mag_full(gun)
	var spare: int = me.spare_of(gun)
	var low := mag <= ceili(full * 0.25)
	var c := UiTheme.RED if low else UiTheme.INK
	var right := r.end.x - 18.0
	var sw := _text(Vector2(right, r.position.y + 58), "/ %d" % spare, 25, UiTheme.INK_SOFT if spare > 0 else UiTheme.RED, 0, false, 2)
	_text(Vector2(right - sw - 10, r.position.y + 58 - _ammo_jolt * 2.0), str(mag), 48 + roundi(_ammo_jolt * 3.0), c, 0, true, 2)
	# one tick for every round left
	var n := full if full <= 60 else 50 # (a belt: one for every two or three)
	var wide := 144.0
	var step := wide / n
	for i in n:
		var x := right - wide + i * step
		draw_rect(Rect2(x, r.position.y + 70, maxf(step - 1.4, 1.2), 9), Color(c, 0.85) if i * full < mag * n else Color(UiTheme.INK, 0.14))
	if me.is_better(gun):
		_text(r.position + Vector2(150, 24), "+", 30, UiTheme.ORANGE, 0, true)
	# the other gun and the grenades, above
	var y := r.position.y - 40.0
	var x := right + 4.0
	if me.grenades_left > 0:
		for i in me.grenades_left:
			_pic(_nade, Rect2(x - 26, y + 2, 24, 26), Color(0, 0, 0, 0.5))
			_pic(_nade, Rect2(x - 27, y + 1, 24, 26))
			x -= 28.0
		x -= 4.0
		var key := Net.key_text("grenade")
		x -= _text(Vector2(x, y + 22), "[%s]" % key, 16, Color(1, 1, 1, 0.75), 4, false, 2) + 20.0
	for kind: Array in [["smoke", 1 if me.gear & BuyMenu.SMOKE else 0, Color(0.62, 0.66, 0.62)], ["flashbang", BuyMenu.flashes(me), Color(0.96, 0.96, 0.9)]]: # (1.32.0)
		if int(kind[1]) <= 0:
			continue
		for i in int(kind[1]):
			_pic(_nade, Rect2(x - 26, y + 2, 24, 26), Color(0, 0, 0, 0.5))
			_pic(_nade, Rect2(x - 27, y + 1, 24, 26), kind[2])
			x -= 28.0
		x -= 4.0
		x -= _text(Vector2(x, y + 22), "[%s]" % Net.key_text(str(kind[0])), 16, Color(1, 1, 1, 0.75), 4, false, 2) + 20.0
	var other: int = me.gun_b if gun == me.gun_a else me.gun_a
	if other >= 0:
		_pic(_outlines[other], Rect2(x - 64 + 1, y + 5, 64, 22), Color(0, 0, 0, 0.5), true)
		_pic(_outlines[other], Rect2(x - 64, y + 4, 64, 22), Color(1, 1, 1, 0.9 if me.mag_of(other) + me.spare_of(other) > 0 else 0.35), true)
		_text(Vector2(x - 70, y + 22), "[%s]" % Net.key_text("weapon_2" if other == me.gun_b else "weapon_1"), 16, Color(1, 1, 1, 0.75), 4, false, 2)
	var say := ""
	if me.reloading:
		say = "Reloading"
	elif mag == 0 and spare == 0:
		say = "No rounds left"
	elif low and spare > 0:
		say = "[%s] reload" % Net.key_text("lock_rotation")
	if say != "" and game.phase == PH.Phase.HUNTING and f.prompt(me).is_empty():
		_text(Vector2(size.x * 0.5, size.y * 0.5 + 118), say, 21, Color(1, 0.96, 0.86, 0.75 + 0.25 * sin(Time.get_ticks_msec() * 0.008)), 6, false, 1)


func _draw_medals() -> void:
	var c := size * 0.5 + Vector2(0, 74)
	if _medals.is_empty():
		return
	var last: Array = _medals[-1]
	var age: float = last[2]
	var a := clampf((MEDAL_TIME - age) / 0.35, 0.0, 1.0)
	var pop := 1.0 + 0.45 * pow(1.0 - clampf(age / 0.16, 0.0, 1.0), 2.0)
	if int(last[1]) > 0 and not (game.fight != null and game.fight.mode == PH.Mode.ZOMBIES): # (Zombies: by the points instead, HordeHud)
		_text(c, "%+d" % int(last[1]), roundi(34 * pop), Color(UiTheme.FLUORO if int(last[1]) > 0 else UiTheme.RED, a), INK_LINE, true, 1)
	var y := c.y + 28.0
	for i in range(_medals.size() - 1, -1, -1):
		var m: Array = _medals[i]
		if m[0] == "":
			continue
		var ma := clampf((MEDAL_TIME - float(m[2])) / 0.35, 0.0, 1.0) * clampf(float(m[2]) / 0.1, 0.0, 1.0)
		_text(Vector2(c.x, y), m[0], 23, Color(1, 1, 1, ma), 6, true, 1)
		y += 27.0


func _draw_banner() -> void:
	var t: float = _banner[2]
	if t > 3.2 or _banner[0] == "":
		return
	var come := 1.0 - pow(1.0 - clampf(t / 0.25, 0.0, 1.0), 3.0)
	var a := clampf((3.2 - t) / 0.4, 0.0, 1.0)
	var w := _wide(_banner[0], 36, true) + 90.0
	var at := Vector2(size.x * 0.5, size.y * 0.205)
	draw_set_transform(at, deg_to_rad(-1.2), Vector2(come, 1.0))
	var r := Rect2(-w * 0.5, -32, w, 60)
	_tape.draw(get_canvas_item(), r) if a >= 1.0 else draw_rect(r, Color(UiTheme.TAPE, a))
	var ink: Color = _banner[1]
	_text(Vector2(0, 11), _banner[0], 36, Color(ink if ink != Color.WHITE else UiTheme.INK, a), 0, true, 1)
	draw_set_transform(Vector2.ZERO)


func round_won(title: String, why: String, c: Color) -> void:
	_round = [title, why, c, 0.0]


func _draw_round() -> void:
	var t: float = _round[3]
	if t > 4.8:
		return
	var come := 1.0 - pow(1.0 - clampf(t / 0.3, 0.0, 1.0), 3.0)
	var a := clampf((4.8 - t) / 0.4, 0.0, 1.0)
	var at := Vector2(size.x * 0.5, size.y * (0.30 if _dead_t <= 0.0 else 0.335)) # (below who got you)
	var w := maxf(_wide(_round[0], 60, true) + 110.0, 420.0)
	draw_set_transform(at, deg_to_rad(-1.5), Vector2.ONE * lerpf(1.25, 1.0, come))
	if a >= 1.0:
		draw_style_box(_tape, Rect2(-w * 0.5, -56, w, 90))
	else:
		draw_rect(Rect2(-w * 0.5, -56, w, 90), Color(UiTheme.TAPE, a))
	_text(Vector2(0, 12), _round[0], 60, Color((_round[2] as Color).darkened(0.12), come * a), 0, true, 1)
	draw_set_transform(Vector2.ZERO)
	_text(at + Vector2(0, 68), _round[1], 26, Color(1, 0.98, 0.92, come * a), 7, true, 1)


func _draw_end() -> void:
	var t: float = _end[3]
	var come := 1.0 - pow(1.0 - clampf(t / 0.3, 0.0, 1.0), 3.0)
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.05, 0.04, 0.03, 0.45 * come))
	var at := Vector2(size.x * 0.5, size.y * 0.42)
	var w := maxf(_wide(_end[0], 96, true) + 130.0, 520.0)
	draw_set_transform(at, deg_to_rad(-2.0), Vector2.ONE * lerpf(1.35, 1.0, come))
	draw_style_box(_tape, Rect2(-w * 0.5, -82, w, 130))
	_text(Vector2(0, 24), _end[0], 96, Color(_end[2], come), 0, true, 1)
	draw_set_transform(Vector2.ZERO)
	_text(at + Vector2(0, 104), _end[1], 32, Color(1, 0.98, 0.92, come), 8, true, 1)


func _draw_count(me: Node, f: Firefight) -> void:
	var c := Vector2(size.x * 0.5, size.y * 0.33)
	var left: float = game.time_left
	var n := ceili(left)
	var fr := n - left
	if _banner[0] == "" or float(_banner[2]) > 3.2: # (news takes the place of the title)
		_text(c + Vector2(0, -86), PH.MODE_NAMES[f.mode], 52, UiTheme.PAPER, 10, true, 1)
	var who := f.start_line(me)
	if f.teams() and me.side > 0: # on a patch of their side's colour (blue letters got lost on the walls and between the names)
		var w := _wide(who[0], 27, true) + 44.0
		_patch(Rect2(c.x - w * 0.5, c.y - 72, w, 40), PH.SIDE_COLORS[me.side].darkened(0.1), me.side)
		_text(c + Vector2(0, -43), who[0], 27, Color.WHITE, 0, true, 1)
	else:
		_text(c + Vector2(0, -46), who[0], 27, who[1], 8, true, 1)
	if not game.now_rules.is_empty():
		var told := MatchRules.told(f.mode, game.now_rules)
		if told.size() > 5:
			var more := told.size() - 4
			told = told.slice(0, 4)
			told.append("and %d more (/rules in chat)" % more)
		var wide := 0.0
		for line in told:
			wide = maxf(wide, _wide(line, 19))
		draw_style_box(_paper, Rect2(c.x - wide * 0.5 - 22, c.y + 84, wide + 44, told.size() * 25 + 18))
		for i in told.size():
			_text(c + Vector2(0, 112 + i * 25), told[i], 19, UiTheme.INK, 0, false, 1)
	if n >= 1 and n <= 9:
		_text(c + Vector2(0, 62), str(n), roundi(lerpf(128.0, 92.0, clampf(fr * 3.0, 0.0, 1.0))), UiTheme.FLUORO if n <= 3 else UiTheme.PAPER, 14, true, 1)


func _draw_dead(me: Node, f: Firefight) -> void:
	var c := Vector2(size.x * 0.5, size.y * 0.16)
	if f.mode == PH.Mode.ZOMBIES:
		HordeHud.draw_gone(self, c)
		return
	var lives: bool = f.mode == PH.Mode.TDM or f.mode == PH.Mode.FFA or f.mode == PH.Mode.ROOM
	if _dead_t < 6.0 or lives:
		var name_px := 36
		var gun := int(_by[2])
		var head: bool = _by[3]
		var line := "You got yourself" if _by[0] == "" else str(_by[0])
		var w := maxf(_wide(line, name_px, true) + (150.0 if gun >= 0 else 20.0) + 70.0, 330.0)
		var r := Rect2(c.x - w * 0.5, c.y - 4, w, 92)
		draw_style_box(_paper, r)
		if _by[0] == "" and gun == Firefight.BY_BOMB:
			line = "The bomb got you"
		_text(Vector2(r.position.x + 24, r.position.y + 28), "" if _by[0] == "" else ("Shot in the head by" if head else ("Beaten by" if gun == Firefight.BY_BASH else ("Blown up by" if gun == Firefight.BY_GRENADE else "Shot by"))), 18, UiTheme.INK_SOFT)
		var ink: Color = (_by[1] as Color).darkened(0.15) if _by[1] is Color else UiTheme.INK
		_text(Vector2(r.position.x + 24, r.position.y + 68), line, name_px, ink, 0, true)
		if gun >= 0:
			_pic(_pics[gun], Rect2(r.end.x - 156, r.position.y + 18, 134, 54), Color.WHITE, true)
	if lives:
		var whole := float(game.rule("respawn"))
		var left := maxf(whole - _dead_t, 0.0)
		var at := Vector2(c.x, c.y + 130)
		draw_arc(at, 27, 0, TAU, 40, Color(0, 0, 0, 0.5), 8.0, true)
		draw_arc(at, 27, -PI * 0.5, -PI * 0.5 + TAU * (1.0 - left / whole), 40, UiTheme.FLUORO, 5.0, true)
		_text(at + Vector2(0, 11), str(ceili(left)), 30, UiTheme.PAPER, 6, true, 1)


func _draw_choice(me: Node) -> void:
	if Loadouts.on(game):
		_draw_classes(me)
		return
	var n := Arsenal.SLOTS.size()
	var row := ceili(n / 2.0) # two rows
	var w := minf(218.0, (size.x - 2.0 * PAD - (row - 1) * 12.0) / row)
	var gap := 12.0
	var x := size.x * 0.5 - (row * w + (row - 1) * gap) * 0.5
	var y := size.y - 330.0
	var now: int = me.gunner.pick if me.gunner != null else 0
	_text(Vector2(size.x * 0.5, y - 16), "Your gun", 25, UiTheme.PAPER, 7, true, 1)
	for i in n:
		var slot: Array = Arsenal.SLOTS[i]
		var on := slot.has(now)
		var gun: int = now if on else int(slot[0])
		var r := Rect2(x + (i % row) * (w + gap), y + floori(float(i) / row) * 136.0 - (5.0 if on else 0.0), w, 124)
		draw_style_box(_paper, r)
		if on:
			draw_rect(r.grow(1.0), UiTheme.FLUORO, false, 5.0)
		_pic(_pics[gun], Rect2(r.position + Vector2(16, 26), Vector2(w - 32, 46)), Color(1, 1, 1, 1.0 if on else 0.8), true)
		_key(r.position + Vector2(8, 7), Net.key_text("weapon_%d" % (i + 1)), 15)
		_text(r.position + Vector2(w * 0.5, 93), Arsenal.gun_name(gun), 21, UiTheme.RED if on else UiTheme.INK, 0, true, 1)
		_text(r.position + Vector2(w * 0.5, 112), Arsenal.LINES[gun], roundi(14.0 * minf(1.0, (w - 14.0) / maxf(_wide(Arsenal.LINES[gun], 14), 1.0))), UiTheme.INK_SOFT, 0, false, 1)
		if slot.size() > 1: # dots: how many guns the key has, and which one
			for k in slot.size():
				var at := r.position + Vector2(w - 14.0 - (slot.size() - 1 - k) * 12.0, 14.0)
				draw_circle(at, 4.5 if int(slot[k]) == gun else 3.0, UiTheme.RED if int(slot[k]) == gun else Color(UiTheme.INK, 0.3))
	_text(Vector2(size.x * 0.5, y + 2 * 136.0 + 14.0), "Number keys pick a gun. Press the key again for its other guns.", 17, Color(UiTheme.PAPER, 0.85), 5, false, 1)


## The classes (Loadouts): a card each, the five and then the three of one's own (1.31.0), the one we want raised; a class's key
## again changes its gun.
func _draw_classes(me: Node) -> void:
	var n := Loadouts.FIRST_CUSTOM + Loadouts.CUSTOM
	var gap := 10.0 if size.x < 1500.0 else 12.0
	var w := minf(220.0, (size.x - 2.0 * PAD - (n - 1) * gap - 14.0) / n)
	var h := 214.0
	var x := size.x * 0.5 - (n * w + (n - 1) * gap + 14.0) * 0.5
	var y := size.y - 330.0 # (clear of the ammo box)
	var want: Array = me.gunner.role_wanted() if me.gunner != null else [0, 0]
	_text(Vector2(x + (Loadouts.FIRST_CUSTOM * (w + gap) - gap) * 0.5, y - 16), "Your class", 25, UiTheme.PAPER, 7, true, 1)
	_text(Vector2(x + Loadouts.FIRST_CUSTOM * (w + gap) + 14.0 + (Loadouts.CUSTOM * (w + gap) - gap) * 0.5, y - 16), "Your own", 25, UiTheme.PAPER, 7, true, 1)
	for i in n:
		var custom := Loadouts.slot(i)
		var on := i == int(want[0])
		var col: Color = Loadouts.COLORS[i] if custom < 0 else Loadouts.CUSTOM_COLOR
		var r := Rect2(x + i * (w + gap) + (14.0 if custom >= 0 else 0.0), y - (8.0 if on else 0.0), w, h)
		var fit := func(t: String, px: int) -> int: return roundi(px * minf(1.0, (w - 14.0) / maxf(_wide(t, px), 1.0)))
		draw_style_box(_paper, r)
		draw_rect(Rect2(r.position + Vector2(6, 6), Vector2(r.size.x - 12, 30)), col)
		draw_rect(Rect2(r.position + Vector2(6, 6), Vector2(r.size.x - 12, 9)), Color(1, 1, 1, 0.18))
		if custom >= 0: # a gold edge on one's own
			draw_rect(Rect2(r.position + Vector2(6, 33), Vector2(r.size.x - 12, 3)), Color(0.95, 0.75, 0.3))
		if on:
			draw_rect(r.grow(1.0), UiTheme.FLUORO, false, 5.0)
		_key(r.position + Vector2(9, 9), Net.key_text("weapon_%d" % (i + 1)), 14)
		var title: String = Loadouts.NAMES[i] if custom < 0 else str(Settings.custom_classes[custom][0])
		_text(r.position + Vector2(w * 0.5 + 12.0, 30), title, fit.call(title, 22) if w < 180.0 else 22, UiTheme.PAPER, 4, true, 1)
		var gun: int
		var side: int
		var knack: int
		var which := 0
		if custom < 0:
			which = int(want[1]) if on else int(Settings.fight_role_gun[i])
			gun = Loadouts.gun(i, which)
			side = int(Loadouts.SIDEARM[i])
			knack = i
		else:
			var c: Array = Settings.custom_classes[custom]
			gun = int(c[1])
			side = int(c[2])
			knack = int(c[3])
		_pic(_pics[gun], Rect2(r.position + Vector2(12, 44), Vector2(w - 24, 50)), Color(1, 1, 1, 1.0 if on else 0.82), true)
		var line1 := Arsenal.gun_name(gun)
		var line2 := "+ " + Arsenal.gun_name(side)
		_text(r.position + Vector2(w * 0.5, 112), line1, fit.call(line1, 16), UiTheme.RED if on else UiTheme.INK, 0, false, 1)
		_text(r.position + Vector2(w * 0.5, 129), line2, fit.call(line2, 14), UiTheme.INK_SOFT, 0, false, 1)
		if custom < 0 and (Loadouts.GUNS[i] as Array).size() > 1: # dots: how many guns the class has, and which one
			var guns: Array = Loadouts.GUNS[i]
			for k in guns.size():
				var at := r.position + Vector2(w * 0.5 + (k - (guns.size() - 1) * 0.5) * 14.0, 140.0)
				draw_circle(at, 4.5 if posmod(which, guns.size()) == k else 3.0, col if posmod(which, guns.size()) == k else Color(UiTheme.INK, 0.3))
		var perks: Array = Loadouts.PERKS[i] if custom < 0 else [Loadouts.KNACKS[knack], Loadouts.KNACK_LINES[knack]]
		for k in 2:
			var line: String = perks[k]
			_text(r.position + Vector2(w * 0.5, 162 + k * 19), line, fit.call(line, 14), UiTheme.INK if k == 0 or custom < 0 else UiTheme.INK_SOFT, 0, custom >= 0 and k == 0, 1)
		var tag: String = Loadouts.LINES[i] if custom < 0 else "Change it in the Locker"
		_text(r.position + Vector2(w * 0.5, 204), tag, fit.call(tag, 13), UiTheme.INK_SOFT, 0, false, 1)
	var hint := "Number keys pick a class. Press it again for its other gun. Make your own in the Locker (Esc)."
	_text(Vector2(size.x * 0.5, y + h + 22.0), hint, 17, Color(UiTheme.PAPER, 0.85), 5, false, 1)


func _draw_prompt(ask: Array) -> void:
	var key: String = ask[0]
	var t: String = ask[1]
	var k: float = ask[2] if ask.size() > 2 else 0.0
	var w := _wide(t, 24) + (_wide(key.to_upper(), 20) + 24.0 if key != "" else 0.0)
	var at := Vector2(size.x * 0.5 - w * 0.5, size.y * 0.5 + 112.0)
	if key != "":
		at.x += _key(at + Vector2(0, -23), key, 20) + 10.0
	_text(at, t, 24, UiTheme.PAPER if ask.size() < 4 or ask[3] else Color(1.0, 0.55, 0.45), 7)
	if k > 0.0:
		var r := Rect2(size.x * 0.5 - 110, size.y * 0.5 + 130, 220, 12)
		draw_rect(r.grow(2), Color(0, 0, 0, 0.6))
		draw_rect(Rect2(r.position, Vector2(r.size.x * clampf(k, 0.0, 1.0), r.size.y)), UiTheme.FLUORO)


## Places that matter, and the own side's people, through the walls.
func _draw_signs(me: Node, f: Firefight) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var from := cam.global_position
	if f.mode == PH.Mode.ZOMBIES or (me.side > 0 and f.teams()):
		for p in game.all_players():
			if p == me or not p.alive or p.side != me.side or p.team != PH.Team.HUNTER or p.down: # (who is down has a sign of their own)
				continue
			var at: Vector3 = p.global_position + Vector3.UP * 2.25
			if cam.is_position_behind(at):
				continue
			var s := cam.unproject_position(at) * (size / get_viewport_rect().size)
			if not Rect2(-200, -200, size.x + 400, size.y + 400).has_point(s):
				continue
			var c: Color = PH.SIDE_COLORS[p.side].lightened(0.2) if f.teams() else Color(0.55, 0.9, 0.5)
			var k := clampf(1.0 - from.distance_to(at) / 70.0, 0.45, 1.0)
			var tri := PackedVector2Array([s + Vector2(-8, -9) * k, s + Vector2(8, -9) * k, s + Vector2(0, 3) * k])
			draw_colored_polygon(PackedVector2Array([s + Vector2(-11, -11) * k, s + Vector2(11, -11) * k, s + Vector2(0, 6) * k]), Color(0, 0, 0, 0.55))
			draw_colored_polygon(tri, c)
			if s.distance_to(size * 0.5) < 90.0:
				_text(s + Vector2(0, -16), p.display_name, 18, c.lightened(0.3), 5, false, 1)
	_placed.clear()
	for sign: Dictionary in f.signs(me):
		_draw_sign(cam, sign, from)


## {"at": place, "text": word, "color": colour, "sub": second line, "busy": it blinks, "share": a ring that fills}
func _draw_sign(cam: Camera3D, s: Dictionary, from: Vector3) -> void:
	var at: Vector3 = s["at"]
	var half := size * 0.5
	var behind := cam.is_position_behind(at)
	var p := cam.unproject_position(at) * (size / get_viewport_rect().size)
	if behind:
		p = half - (p - half) * 4.0
		p.y = maxf(p.y, size.y * 0.75)
	var edge := Rect2(90, 120, size.x - 180, size.y - 300)
	var off := behind or not edge.has_point(p)
	p = p.clamp(edge.position, edge.end)
	var gun_top := size.y - PAD - 92.0 - 56.0 # (1.32.0) the weapon box and the grenades above it stay readable
	if p.x > size.x - PAD - 380.0 and p.y + 72.0 > gun_top:
		p.y = gun_top - 72.0
	if off: # two at the same edge stand below each other
		for i in 3:
			for q in _placed:
				if absf(q.x - p.x) < 110.0 and absf(q.y - p.y) < 92.0:
					p.y = q.y - 94.0 if q.y > size.y * 0.5 else q.y + 94.0
		_placed.append(p)
	var c: Color = s["color"]
	var blink := 1.0 if not s.get("busy", false) else 0.7 + 0.3 * sin(Time.get_ticks_msec() * 0.012)
	var near := clampf(p.distance_to(half) / 120.0, 0.35, 1.0) if not off else 1.0 # (out of the way of the aim)
	var a := near * blink * _show
	var d := PackedVector2Array([p + Vector2(0, -20), p + Vector2(20, 0), p + Vector2(0, 20), p + Vector2(-20, 0)])
	var d2 := PackedVector2Array([p + Vector2(0, -24), p + Vector2(24, 0), p + Vector2(0, 24), p + Vector2(-24, 0)])
	draw_colored_polygon(d2, Color(0.05, 0.04, 0.03, 0.65 * a))
	draw_colored_polygon(d, Color(c, 0.92 * a))
	_text(p + Vector2(0, 9), s.get("letter", "!"), 25, Color(1, 1, 1, a), 0, true, 1)
	if float(s.get("share", 0.0)) > 0.0:
		draw_arc(p, 30, -PI * 0.5, -PI * 0.5 + TAU * float(s["share"]), 40, Color(UiTheme.FLUORO, a), 5.0, true)
	var dist := from.distance_to(at)
	_text(p + Vector2(0, 45), s["text"], 19, Color(1, 1, 1, a), 5, true, 1)
	_text(p + Vector2(0, 64), "%d m%s" % [roundi(dist), "  ·  " + str(s["sub"]) if str(s.get("sub", "")) != "" else ""], 16, Color(1, 1, 1, 0.85 * a), 4, false, 1)
	if off:
		var way := (p - half).normalized()
		var tip := p + way * 40.0
		var side := Vector2(-way.y, way.x) * 9.0
		draw_colored_polygon(PackedVector2Array([tip, tip - way * 13.0 + side, tip - way * 13.0 - side]), Color(c, a))


# ------------------------------------------------------------------ the list on Tab, and the vote under the results

class Board extends Control:
	## Everybody with their kills: one sheet for each side, or a single one.
	var game: Node
	var hud: FightHud
	var _paper: StyleBox
	var _t := 0.0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_paper = UiTheme.card("paper_tape", true)

	func _process(delta: float) -> void:
		_t += delta
		if visible and _t > 0.1:
			_t = 0.0
			queue_redraw()

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), UiTheme.DIM * Color(1, 1, 1, 0.7))
		var f: Firefight = game.fight
		var list: Array = game.all_players().filter(func(p: Node) -> bool: return p.team == PH.Team.HUNTER)
		list.sort_custom(func(a: Node, b: Node) -> bool: return a.score > b.score if a.score != b.score else a.deaths < b.deaths)
		var mid := size.x * 0.5
		var head: String = "%s  ·  %s" % [PH.MODE_NAMES[f.mode], MapBuilder.map_name(game.map_id)]
		_t2(Vector2(mid, size.y * 0.15), head, 40, UiTheme.PAPER, true, 1, 10)
		if f.teams():
			_sheet(Rect2(mid - 660, size.y * 0.15 + 34, 640, 0), list.filter(func(p: Node) -> bool: return p.side == PH.RED), PH.RED)
			_sheet(Rect2(mid + 20, size.y * 0.15 + 34, 640, 0), list.filter(func(p: Node) -> bool: return p.side == PH.BLUE), PH.BLUE)
		else:
			_sheet(Rect2(mid - 380, size.y * 0.15 + 34, 760, 0), list, 0)

	func _t2(at: Vector2, t: String, px: int, c: Color, marker := false, align := 0, outline := 0) -> void:
		var font: Font = UiTheme.marker() if marker else UiTheme.body()
		var w := font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
		at.x -= [0.0, w * 0.5, w][align]
		if outline > 0:
			draw_string_outline(font, at, t, HORIZONTAL_ALIGNMENT_LEFT, -1, px, outline, Color(0, 0, 0, 0.8))
		draw_string(font, at, t, HORIZONTAL_ALIGNMENT_LEFT, -1, px, c)

	func _sheet(r: Rect2, list: Array, side: int) -> void:
		var f: Firefight = game.fight
		var horde: bool = f.mode == PH.Mode.ZOMBIES
		var top := 92.0 if side > 0 else 44.0
		var row := 38.0
		r.size.y = top + maxi(list.size(), 1) * row + 22.0
		draw_style_box(_paper, r)
		if side > 0:
			hud_patch(Rect2(r.position + Vector2(18, 16), Vector2(r.size.x - 36, 42)), PH.SIDE_COLORS[side])
			_t2(r.position + Vector2(34, 47), PH.SIDE_NAMES[side], 30, Color.WHITE, true)
			_t2(Vector2(r.end.x - 34, r.position.y + 47), str(f.red if side == PH.RED else f.blue), 32, Color.WHITE, true, 2)
		var cols := [r.end.x - 330.0, r.end.x - 250.0, r.end.x - 170.0, r.end.x - 92.0, r.end.x - 24.0]
		var y := r.position.y + top - 8.0
		var names := ["Kills", "Deaths", "Assists", "Score", "Ping"] if not horde else ["Kills", "Downs", "Helped", "Points", "Ping"]
		for i in 5:
			_t2(Vector2(cols[i], y), names[i], 16, UiTheme.INK_SOFT, false, 2)
		y += 8.0
		for p: Node in list:
			var mine: bool = p == game.local_player()
			if mine:
				draw_rect(Rect2(r.position.x + 14, y + 3, r.size.x - 28, row - 5), Color(UiTheme.FLUORO, 0.5))
			draw_line(Vector2(r.position.x + 18, y + row), Vector2(r.end.x - 18, y + row), Color(UiTheme.INK, 0.14), 1.0)
			var a := 1.0 if p.alive else 0.45
			var c: Color = UiTheme.INK
			draw_circle(Vector2(r.position.x + 30, y + row * 0.5 + 1), 7.0, Color(f.shirt(p), a))
			_t2(Vector2(r.position.x + 46, y + 27), str(p.display_name).left(18) + ("" if p.alive else "  (out)" if f.mode == PH.Mode.BOMB else ""), 22, Color(c, a))
			var v := [p.finds, p.deaths, p.taunts, p.score, hud.hud._ping_text(p.peer_id)]
			for i in 5:
				_t2(Vector2(cols[i], y + 27), str(v[i]), 22 if i < 4 else 17, Color(c, a if i < 4 else 0.6), false, 2)
			y += row

	func hud_patch(r: Rect2, c: Color) -> void:
		draw_rect(r, c)
		for i in 5:
			var y := r.position.y + r.size.y * (i + 0.5) / 5.0
			draw_line(Vector2(r.position.x + 2, y), Vector2(r.end.x - 2, y + 0.6), Color(0, 0, 0, 0.05), 2.5)


class MapVote extends Control:
	## Under the results: the next map, one key each.
	var game: Node

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		custom_minimum_size = Vector2(0, 62)

	func _process(_delta: float) -> void:
		if is_visible_in_tree():
			queue_redraw()

	func _draw() -> void:
		var n: int = game.vote_choices()
		var games: Array = game.vote_options
		var gap := 10.0
		var w := (size.x - gap * (n - 1)) / n
		var me: Node = game.local_player()
		var font := UiTheme.body()
		for i in n:
			var r := Rect2(i * (w + gap), 0, w, 58)
			var mine: bool = me != null and me.my_vote == i
			var votes := int(game.vote_counts.get(i, 0))
			draw_rect(r, Color(UiTheme.FLUORO, 0.75) if mine else Color(UiTheme.INK, 0.08))
			draw_rect(r, Color(UiTheme.INK, 0.55 if mine else 0.2), false, 2.0)
			draw_string(UiTheme.marker(), r.position + Vector2(10, 37), str(i + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 26, UiTheme.RED)
			if games.is_empty():
				draw_string(font, r.position + Vector2(36, 26), MapBuilder.map_name(game.vote_map(i)), HORIZONTAL_ALIGNMENT_LEFT, w - 40, 19, UiTheme.INK)
				draw_string(font, r.position + Vector2(36, 47), PH.plural(votes, "vote") if votes > 0 else "next map?", HORIZONTAL_ALIGNMENT_LEFT, w - 40, 15, UiTheme.INK_SOFT)
			else: # (1.32.0) the end of a match: a game and its map
				var g: Array = games[i]
				draw_string(font, r.position + Vector2(36, 24), PH.MODE_NAMES[int(g[0])], HORIZONTAL_ALIGNMENT_LEFT, w - 40, 18, UiTheme.INK)
				draw_string(font, r.position + Vector2(36, 45), MapBuilder.map_name(int(g[1])) + ("  ·  " + PH.plural(votes, "vote") if votes > 0 else ""),
					HORIZONTAL_ALIGNMENT_LEFT, w - 40, 15, UiTheme.INK_SOFT)
