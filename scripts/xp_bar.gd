class_name XpBar
extends Control
## Experience while you play (1.31.0): a bar at the bottom of the screen with your rank badge, what the round has earned so far
## laid over it in yellow, and "+N XP Kill" rising from it each time you earn some (worked out here the way the server will at the
## end: Progress.fight_worth / wave_worth, or points in prop hunt). The round's real experience comes at its end
## (game.gd _earned -> LevelCard); when the card's count passes a new level, that gets the middle of the screen too (level_up).
## Only for a player with a locker (Progress.active()).

const WIDE := 420.0
const LEVEL_UP := 3.6 # s the level-up stays in the middle

var game: Node
var _badge: LevelBadge
var _last := -1 # what the round was worth when we last looked
var _kills := 0
var _base := -1 # prop hunt: our score when the round began
var _was_playing := false
var _round := 0 # experience this round has earned so far (shown, not yet given)
var _pops: Array = [] # [text, age, x]
var _shown := 0.0 # what the bar shows, rising towards the truth
var _up: Array = [] # the level-up: [level, unlocks, age]
var _up_node: Control # (drawn on a child of its own, so that it can fade as a whole)
var _font: Font


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_font = UiTheme.marker()
	_badge = LevelBadge.new(Progress.level(), 50.0)
	add_child(_badge)
	_up_node = Control.new()
	_up_node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_up_node.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_up_node.draw.connect(_draw_level_up)
	add_child(_up_node)


## The phase changed or a new round began: start counting again.
func fresh() -> void:
	_last = -1
	_base = -1
	_round = 0


## What the round so far is worth, as the server will reckon it at its end.
func _worth(me: Node) -> int:
	if not game.gunning():
		if _base < 0 or int(me.score) < _base:
			_base = int(me.score)
		return Progress.XP_POINT * maxi(int(me.score) - _base, 0)
	if int(game.fight.mode) == PH.Mode.ZOMBIES:
		return Progress.wave_worth(game.fight.horde.lasted()) if game.fight.horde != null else 0
	return Progress.fight_worth(int(me.finds), int(me.taunts))


## The round's experience has been given: the bar fills with it from where it was.
func earned(from: int, _to: int) -> void:
	_round = 0
	_base = -1
	_shown = float(from)


## LevelCard: its count has just passed level `lv`, which brought `got` (Progress.UNLOCKS entries).
func level_up(lv: int, got: Array) -> void:
	_up = [lv, got, 0.0]


## The level-up goes over everything (the end-of-match board too): the HUD gives it its top layer.
func raise(layer: CanvasLayer) -> void:
	_up_node.reparent(layer, false)
	_up_node.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _process(delta: float) -> void:
	var me: Node = game.local_player() if game != null else null
	var playing: bool = me != null and Progress.active() and (game.phase == PH.Phase.HIDING or game.phase == PH.Phase.HUNTING)
	if me != null and playing:
		var now := _worth(me)
		if not _was_playing or _last < 0 or now < _last: # (a new round: what was there already is not new)
			_last = now
			_kills = int(me.finds)
		elif now > _last:
			var why := ""
			if game.gunning():
				why = "Round" if int(game.fight.mode) == PH.Mode.ZOMBIES else ("Kill" if int(me.finds) > _kills else "Assist")
			_kills = int(me.finds)
			var got := mini(now - _last, maxi(1000 - Progress.XP_PLAYED - Progress.XP_WON - _round, 0)) # (game.gd gives at most 1000 for a round)
			_last = now
			if got > 0:
				_round += got
				_pops.append(["+%d XP" % got + ("  " + why if why != "" else ""), 0.0, randf_range(-24.0, 24.0)])
				Sfx.play_ui(self, "xp_tick", -10.0)
	_was_playing = playing
	for p: Array in _pops:
		p[1] = float(p[1]) + delta
	_pops = _pops.filter(func(p: Array) -> bool: return float(p[1]) < 1.6)
	_shown = move_toward(_shown, float(Progress.xp), maxf(absf(float(Progress.xp) - _shown) * 2.5, 60.0) * delta)
	if not _up.is_empty():
		_up[2] = float(_up[2]) + delta
		_up_node.modulate.a = minf(float(_up[2]) * 4.0, 1.0) * (1.0 - smoothstep(LEVEL_UP - 0.6, LEVEL_UP, float(_up[2])))
		if float(_up[2]) > LEVEL_UP:
			_up = []
	_up_node.visible = (get_parent() as CanvasLayer).visible if get_parent() is CanvasLayer else true # (F1 hides it with the HUD)
	_up_node.queue_redraw()
	visible = playing or not _up.is_empty()
	_badge.visible = playing
	if playing:
		_badge.level = Progress.at(int(_shown))[0]
		_badge.position = Vector2(size.x * 0.5 - WIDE * 0.5 - 58.0, size.y - 60.0)
	queue_redraw()


func _draw() -> void:
	if not _badge.visible:
		return
	var at := Progress.at(int(_shown))
	var cost := float(Progress.cost(at[0]))
	var r := Rect2(size.x * 0.5 - WIDE * 0.5, size.y - 26.0, WIDE, 12.0)
	var col: Color = Progress.RANKS[Progress.rank_of(at[0])][2]
	var plate := Rect2(r.position - Vector2(30.0, 30.0), r.size + Vector2(40.0, 38.0)) # a dark plate it all sits on
	draw_style_box(_plate(), plate)
	draw_rect(r.grow(2.0), Color(0, 0, 0, 0.7))
	draw_rect(r, Color(1, 1, 1, 0.1))
	var have := clampf(float(at[1]) / cost, 0.0, 1.0)
	var will := clampf((float(at[1]) + _round + Progress.XP_PLAYED) / cost, 0.0, 1.0) if at[0] < Progress.MAX_LEVEL else have
	draw_rect(Rect2(r.position, Vector2(r.size.x * will, r.size.y)), Color(UiTheme.FLUORO, 0.4 + 0.15 * sin(Time.get_ticks_msec() * 0.006)))
	var full := Rect2(r.position, Vector2(r.size.x * have, r.size.y))
	draw_rect(full, col)
	draw_rect(Rect2(full.position, Vector2(full.size.x, r.size.y * 0.4)), Color(col.lightened(0.55), 0.8)) # its shine
	if have > 0.01:
		draw_rect(Rect2(full.end.x - 2.0, r.position.y - 1.0, 3.0, r.size.y + 2.0), Color(1, 1, 1, 0.9))
	for i in range(1, 10): # tenths
		draw_line(r.position + Vector2(r.size.x * i / 10.0, 0), r.position + Vector2(r.size.x * i / 10.0, r.size.y), Color(0, 0, 0, 0.4), 1.0)
	_text(r.position + Vector2(0, -8), "LEVEL %d  %s" % [at[0], Progress.rank_name(at[0]).to_upper()], 17, col.lightened(0.45), 0, Color(0, 0, 0, 0.85))
	var right := "%d / %d XP" % [at[1], int(cost)] if at[0] < Progress.MAX_LEVEL else "TOP LEVEL"
	if _round > 0:
		right = "+%d   " % (_round + Progress.XP_PLAYED) + right
	var w := _font.get_string_size(right, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
	_text(Vector2(r.end.x - w, r.position.y - 8.0), right, 16, Color(1, 1, 1, 0.95), 0, Color(0, 0, 0, 0.85))
	for i in _pops.size(): # (1.32.0) quick ones stack one above the other instead of on top of each other
		var p: Array = _pops[i]
		var k := float(p[1]) / 1.6
		var a := 1.0 - smoothstep(0.6, 1.0, k)
		var pos := Vector2(r.end.x - 40.0 + float(p[2]) * 0.4, r.position.y - 26.0 - k * 70.0 - (_pops.size() - 1 - i) * 30.0)
		_text(pos, str(p[0]), int(lerpf(30.0, 22.0, minf(k * 3.0, 1.0))), Color(UiTheme.FLUORO, a), 1, Color(0, 0, 0, 0.75 * a))


## A new level: its badge big in the middle, the rank under it, and what it brought.
func _draw_level_up() -> void:
	if _up.is_empty():
		return
	var ci := _up_node
	var t := float(_up[2])
	var lv := int(_up[0])
	var pop := 1.0 + 0.35 * exp(-t * 7.0) * cos(t * 22.0)
	var c := Vector2(size.x * 0.5, size.y * 0.3)
	var col: Color = Progress.RANKS[Progress.rank_of(lv)][2]
	var lines: Array = _up[1]
	# a dark band across the screen, soft at its edges, so it reads over anything
	var top := c.y - 118.0
	var bottom := c.y + 195.0 + lines.size() * 30.0 # (below the last line of what it brought)
	var open := minf(t * 5.0, 1.0)
	var mid := (top + bottom) * 0.5
	var half := (bottom - top) * 0.5 * ease(open, 0.4)
	var dark := Color(0.02, 0.02, 0.04, 0.78)
	var clear := Color(dark, 0.0)
	var w := size.x
	for band: Array in [[mid - half - 26.0, mid - half, clear, dark], [mid - half, mid + half, dark, dark], [mid + half, mid + half + 26.0, dark, clear]]:
		ci.draw_polygon(PackedVector2Array([Vector2(0, band[0]), Vector2(w, band[0]), Vector2(w, band[1]), Vector2(0, band[1])]),
			PackedColorArray([band[2], band[2], band[3], band[3]]))
	for k in 2: # thin rank-coloured rules along it
		var y := mid + (half + 2.0) * (1.0 if k else -1.0)
		ci.draw_line(Vector2(w * 0.5 - w * 0.4 * open, y), Vector2(w * 0.5 + w * 0.4 * open, y), Color(col.lightened(0.25), 0.8), 2.0)
	# light turning behind the badge
	for i in 14:
		var a := t * 0.5 + i * TAU / 14.0
		var r := 210.0 * open
		ci.draw_colored_polygon(PackedVector2Array([c, c + Vector2.from_angle(a - 0.07) * r, c + Vector2.from_angle(a + 0.07) * r]),
			Color(col.lightened(0.4), 0.16))
	for i in 3: # rings going out
		var k := fposmod(t * 0.9 + i / 3.0, 1.0)
		ci.draw_arc(c, 70.0 + k * 150.0, 0, TAU, 64, Color(col.lightened(0.3), (1.0 - k) * 0.6), 3.0, true)
	var s := 150.0 * pop
	LevelBadge.draw(ci, Rect2(c - Vector2(s, s) * 0.5, Vector2(s, s)), lv, t)
	_text(c + Vector2(0, s * 0.5 + 62.0), "LEVEL UP!", 64, UiTheme.FLUORO, 1, Color(0, 0, 0, 0.9), ci)
	_text(c + Vector2(0, s * 0.5 + 98.0), "Level %d  ·  %s" % [lv, Progress.rank_name(lv)], 28, col.lightened(0.5), 1, Color(0, 0, 0, 0.9), ci)
	var y := c.y + s * 0.5 + 132.0
	for u: Array in lines:
		_text(Vector2(c.x, y), "New in your locker:  " + Progress.title(u), 23, Color.WHITE, 1, Color(0, 0, 0, 0.9), ci)
		y += 30.0


static var _plate_box: StyleBoxFlat


static func _plate() -> StyleBoxFlat:
	if _plate_box == null:
		_plate_box = StyleBoxFlat.new()
		_plate_box.bg_color = Color(0.05, 0.05, 0.07, 0.62)
		_plate_box.set_corner_radius_all(10)
		_plate_box.border_color = Color(1, 1, 1, 0.12)
		_plate_box.set_border_width_all(1)
	return _plate_box


## align: 0 left, 1 middle.
func _text(at: Vector2, s: String, px: int, col: Color, align: int, outline := Color(0, 0, 0, 0.7), on: CanvasItem = null) -> void:
	var ci: CanvasItem = on if on != null else self
	var w := _font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var p := at - Vector2(w * 0.5 if align == 1 else 0.0, 0)
	ci.draw_string_outline(_font, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, px, 5, outline)
	ci.draw_string(_font, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, px, col)
