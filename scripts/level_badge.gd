class_name LevelBadge
extends Control
## A level drawn as a rank emblem (1.31.0): its shape, colour and trim come from the rank (Progress.rank), the number sits in the
## middle. On the scoreboard, the XP bar, the level card and the locker. The top rank shimmers.

var level := 1:
	set(v):
		level = clampi(v, 1, Progress.MAX_LEVEL)
		queue_redraw()
var _t := 0.0


func _init(lv := 1, px := 34.0) -> void:
	level = lv
	custom_minimum_size = Vector2(px, px)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	if Progress.rank_of(level) >= 4 and is_visible_in_tree(): # (the two highest ranks glow and shimmer)
		_t += delta
		queue_redraw()


func _draw() -> void:
	draw(self, Rect2(Vector2.ZERO, size), level, _t)


## Draws the emblem of `lv` into `r` on any canvas item.
static func draw(ci: CanvasItem, r: Rect2, lv: int, t := 0.0) -> void:
	var rank := Progress.rank_of(lv)
	var col: Color = Progress.RANKS[rank][2]
	var s := minf(r.size.x, r.size.y)
	var c := r.get_center()
	var dark := col.darkened(0.55)
	if rank >= 4: # a soft glow behind it
		for i in 4:
			ci.draw_circle(c, s * (0.62 - i * 0.05), Color(col, 0.06 + 0.04 * sin(t * 3.0)))
	if rank >= 3: # wings
		for side: float in [-1.0, 1.0]:
			for k in 3:
				var y := c.y - s * 0.12 + k * s * 0.12
				var w := PackedVector2Array([Vector2(c.x + side * s * 0.3, y), Vector2(c.x + side * s * (0.72 - k * 0.1), y - s * 0.1),
					Vector2(c.x + side * s * (0.66 - k * 0.1), y + s * 0.04), Vector2(c.x + side * s * 0.3, y + s * 0.1)])
				ci.draw_colored_polygon(w, col.darkened(0.1 + k * 0.12))
	var pts := _shape(rank, c, s * 0.46)
	var out := PackedVector2Array()
	for p in pts:
		out.append(c + (p - c) * 1.13)
	ci.draw_colored_polygon(out, dark)
	var cols := PackedColorArray()
	for p in pts: # lighter at the top, like a pressed metal badge
		var k := clampf((p.y - (c.y - s * 0.46)) / (s * 0.92), 0.0, 1.0)
		cols.append(col.lightened(0.35 * (1.0 - k)).darkened(0.15 * k))
	ci.draw_polygon(pts, cols)
	var inner := PackedVector2Array()
	for p in pts:
		inner.append(c + (p - c) * 0.8)
	inner.append(inner[0])
	ci.draw_polyline(inner, Color(1, 1, 1, 0.35), maxf(s * 0.03, 1.0), true)
	if rank >= 5: # the top rank: a shine running over it
		var x := fposmod(t * 0.6, 1.6) - 0.3
		var band := PackedVector2Array([c + Vector2((x - 0.5) * s, -s * 0.5), c + Vector2((x - 0.38) * s, -s * 0.5), c + Vector2((x - 0.62) * s, s * 0.5), c + Vector2((x - 0.74) * s, s * 0.5)])
		var clip := Geometry2D.intersect_polygons(band, pts)
		for poly in clip:
			ci.draw_colored_polygon(poly, Color(1, 1, 1, 0.35))
	# stars under the number: how far into its rank (none at its first level, three near its end; the top rank has all three)
	var stars := 3 if rank >= 5 else mini((lv - int(Progress.RANKS[rank][0])) / 3, 3)
	for i in stars:
		var at := c + Vector2((i - (stars - 1) * 0.5) * s * 0.17, s * 0.3)
		_star(ci, at, s * 0.06, Color(1, 1, 1, 0.9))
	var font := UiTheme.marker()
	var px := int(s * (0.42 if lv < 10 else 0.36))
	var text := str(lv)
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var base := c + Vector2(-w * 0.5, px * 0.32 - s * 0.04)
	ci.draw_string_outline(font, base, text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, maxi(int(s * 0.08), 2), dark.darkened(0.3))
	ci.draw_string(font, base, text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, Color(1, 1, 1))


## The outline of each rank: a shield, a shield with a point, a star, a hexagon, a diamond, a crest.
static func _shape(rank: int, c: Vector2, r: float) -> PackedVector2Array:
	var p := PackedVector2Array()
	match rank:
		0: # Rookie: a plain shield
			p = PackedVector2Array([Vector2(-0.82, -0.85), Vector2(0.82, -0.85), Vector2(0.82, 0.15), Vector2(0.0, 1.0), Vector2(-0.82, 0.15)])
		1: # Veteran: a shield with notched shoulders
			p = PackedVector2Array([Vector2(-0.9, -0.7), Vector2(-0.55, -0.95), Vector2(0.0, -0.8), Vector2(0.55, -0.95), Vector2(0.9, -0.7),
				Vector2(0.85, 0.2), Vector2(0.0, 1.0), Vector2(-0.85, 0.2)])
		2: # Elite: a star
			for i in 10:
				var a := -PI * 0.5 + TAU * i / 10.0
				p.append(Vector2(cos(a), sin(a)) * (1.0 if i % 2 == 0 else 0.62))
		3: # Master: a hexagon
			for i in 6:
				var a := TAU * i / 6.0
				p.append(Vector2(cos(a), sin(a)) * 0.95)
		4: # Legend: a cut diamond
			p = PackedVector2Array([Vector2(0.0, -1.0), Vector2(0.62, -0.55), Vector2(0.9, 0.0), Vector2(0.0, 1.0), Vector2(-0.9, 0.0), Vector2(-0.62, -0.55)])
		_: # Mythic: a crest with three points
			p = PackedVector2Array([Vector2(-0.9, -0.55), Vector2(-0.55, -0.75), Vector2(-0.3, -1.0), Vector2(0.0, -0.78), Vector2(0.3, -1.0),
				Vector2(0.55, -0.75), Vector2(0.9, -0.55), Vector2(0.75, 0.35), Vector2(0.0, 1.0), Vector2(-0.75, 0.35)])
	var out := PackedVector2Array()
	for v in p:
		out.append(c + v * r)
	return out


static func _star(ci: CanvasItem, at: Vector2, r: float, col: Color) -> void:
	var p := PackedVector2Array()
	for i in 10:
		var a := -PI * 0.5 + TAU * i / 10.0
		p.append(at + Vector2(cos(a), sin(a)) * r * (1.0 if i % 2 == 0 else 0.45))
	ci.draw_colored_polygon(p, col)
