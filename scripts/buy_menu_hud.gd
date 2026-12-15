class_name BuyHud
extends Control
## Bomb's buy menu (1.31.0, BuyMenu): the "buy" key opens it in the buy time near where one started. Four shelves; a number key
## picks a shelf and then a thing on it, or click one. Prices are green when the money is there, red when not. While it is shut,
## the money (and the vest) sits over the health, with a reminder while buying is open. What the round paid slides in next to it.

const SHAKE := 0.35

var game: Node
var open := false
var _cat := -1 # the shelf the number keys are in (-1 = choosing a shelf)
var _hover := -1 # ITEMS index under the mouse
var _cards := {} # ITEMS index -> Rect2 (where it was drawn)
var _flash := {} # ITEMS index -> [time left, bought]
var _note := ["", 0.0] # a word on the menu: why not, and how long it stays
var _paid: Array = [] # [money, won, age]
var _pics: Array[Texture2D] = []
var _paper: StyleBox
var _card: StyleBox
var _dymo: StyleBox
var _t := 0.0
var _tested := -1


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for i in Arsenal.COUNT:
		_pics.append(load("res://assets/art/gun_%d.png" % i))
	_paper = UiTheme.card("paper", false, 26, 22)
	_card = UiTheme.card("paper", true, 10, 8)
	_dymo = UiTheme.dymo_box()


func _me() -> Node:
	return game.local_player() if game != null else null


func _bomb() -> BombFight:
	return game.fight.bomb if game != null and game.fight != null else null


func _on() -> bool:
	return game != null and game.fight != null and BuyMenu.on(game) and game.gunning()


func set_open(on: bool) -> void:
	if on == open:
		return
	open = on
	_cat = -1
	_hover = -1
	mouse_filter = Control.MOUSE_FILTER_STOP if on else Control.MOUSE_FILTER_IGNORE
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if on else Input.MOUSE_MODE_CAPTURED
	if on:
		Sfx.play_ui(self, "buy_open", 0.0) # (a soft file: the others are set to meet it, about -19 dB at their loudest)


## The server's answer to a purchase.
func answer(id: String, ok: bool) -> void:
	var i := _index(id)
	if i >= 0:
		_flash[i] = [SHAKE if not ok else 0.6, ok]
	if ok:
		var gear := int(BuyMenu.ITEMS[i][4]) < 0 # (no gun: vest, helmet, grenades, kit)
		Sfx.play_ui(self, "buy_gear" if gear else "buy_gun", -7.5 if gear else -3.5)
	else:
		Sfx.play_ui(self, "buy_denied", -6.0)
		_say("Buying is over" if not _bomb().may_buy(_me()) else "Not now")


## The round's pay arrived.
func paid(money: int, won: bool) -> void:
	_paid = [money, won, 0.0]


func _index(id: String) -> int:
	for i in BuyMenu.ITEMS.size():
		if BuyMenu.ITEMS[i][0] == id:
			return i
	return -1


func _say(t: String) -> void:
	_note = [t, 1.6]


func _try(i: int) -> void:
	var me := _me()
	if me == null or i < 0 or i >= BuyMenu.ITEMS.size():
		return
	var id: String = BuyMenu.ITEMS[i][0]
	var why := BuyMenu.why_not(me, id, _bomb().defend())
	if why != "":
		_flash[i] = [SHAKE, false]
		Sfx.play_ui(self, "buy_denied", -6.0)
		_say(why)
		return
	_bomb().ask_buy(id)


func _input(event: InputEvent) -> void:
	if game == null or not _on():
		return
	var me := _me()
	if event.is_action_pressed("buy") and not event.is_echo():
		if open:
			set_open(false)
		elif me != null and _bomb().may_buy(me) and not game.input_blocked():
			set_open(true)
		elif me != null and me.alive:
			_say("You can buy at the start of a round, near where you started")
		get_viewport().set_input_as_handled()
		return
	if not open:
		return
	if event.is_action_pressed("ui_cancel"):
		if _cat >= 0:
			_cat = -1
		else:
			set_open(false)
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and not event.is_echo() and (event as InputEventKey).keycode == KEY_BACKSPACE:
		_cat = -1
		get_viewport().set_input_as_handled()
		return
	for k in BuyMenu.CATS.size():
		if event.is_action_pressed("weapon_%d" % (k + 1)):
			if _cat < 0:
				_cat = k
				Sfx.play_ui(self, "ui_card", -14.0)
			else:
				var on_shelf := _shelf(_cat)
				if k < on_shelf.size():
					_try(on_shelf[k])
			get_viewport().set_input_as_handled()
			return


func _gui_input(event: InputEvent) -> void:
	if not open:
		return
	if event is InputEventMouseMotion:
		_hover = -1
		for i: int in _cards:
			if (_cards[i] as Rect2).has_point(event.position):
				_hover = i
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if _hover >= 0:
			_try(_hover)
		accept_event()


func _shelf(c: int) -> Array[int]:
	var out: Array[int] = []
	for i in BuyMenu.ITEMS.size():
		if int(BuyMenu.ITEMS[i][3]) == c:
			out.append(i)
	return out


func _process(delta: float) -> void:
	_t += delta
	for i: int in _flash.keys():
		_flash[i][0] = float(_flash[i][0]) - delta
		if float(_flash[i][0]) <= 0.0:
			_flash.erase(i)
	_note[1] = maxf(float(_note[1]) - delta, 0.0)
	if not _paid.is_empty():
		_paid[2] = float(_paid[2]) + delta
		if float(_paid[2]) > 4.0:
			_paid = []
	var me := _me()
	if me != null and _on() and _bomb().may_buy(me) and _tested != _bomb().round_no: # test hooks: --buy=ak,helmet buys at every round's start,
		_tested = _bomb().round_no # --buy-look opens the menu and points at the AK (--buy-look=pdw: at that)
		for id in str(Net.args.get("buy", "")).split(",", false):
			_bomb().ask_buy(id)
		if Net.args.has("buy-look"):
			set_open(true)
			var look := str(Net.args["buy-look"])
			_hover = _index(look) if _index(look) >= 0 else _index("ak")
	if open and (me == null or not _on() or not _bomb().may_buy(me)):
		set_open(false)
		if me != null and me.alive:
			_say("Buying is over")
	queue_redraw()


# ------------------------------------------------------------------ drawing

func _draw() -> void:
	var me := _me()
	if me == null or not _on() or DisplayServer.get_name() == "headless" or not game.hud.visible: # (F1 hides the HUD: this too)
		return
	_draw_wallet(me)
	if open:
		_draw_menu(me)


## Shut: the money and the vest over the health; a reminder while buying is open; the round's pay.
func _draw_wallet(me: Node) -> void:
	if not me.alive and _paid.is_empty():
		return
	var at := Vector2(20.0, size.y - 112.0)
	var money := "$" + _thousands(me.cash)
	var w := _wide(money, 30, true) + 28.0
	var r := Rect2(at, Vector2(w, 42))
	draw_style_box(_card, r)
	_text(r.position + Vector2(14, 32), money, 30, UiTheme.GREEN, 0, true)
	var x := r.end.x + 10.0
	if me.armor > 0:
		var a := Rect2(Vector2(x, at.y), Vector2(118 if me.gear & BuyMenu.HELMET else 92, 42))
		draw_style_box(_card, a)
		_shield(a.position + Vector2(22, 21), 14.0, Color(0.25, 0.45, 0.75))
		if me.gear & BuyMenu.HELMET:
			_helmet(a.position + Vector2(44, 23), 10.0, Color(0.3, 0.35, 0.3))
		_text(Vector2(a.end.x - 10, a.position.y + 29), str(me.armor), 20, UiTheme.INK, 0, true, 2)
		x = a.end.x + 10.0
	if me.gear & BuyMenu.KIT:
		var k := Rect2(Vector2(x, at.y), Vector2(44, 42))
		draw_style_box(_card, k)
		_kit_icon(k.get_center(), 12.0)
		x = k.end.x + 10.0
	if not open and me.alive and _bomb().may_buy(me):
		var left := ceili(_bomb().buy_left())
		var hint := "%s  Buy  ·  %d s" % [Net.key_text("buy").to_upper(), left]
		var pulse := 0.75 + 0.25 * sin(_t * 5.0)
		var hr := Rect2(Vector2(x, at.y + 6.0), Vector2(_wide(hint, 18) + 22.0, 30))
		draw_rect(hr, Color(UiTheme.FLUORO, pulse))
		_text(hr.position + Vector2(11, 22), hint, 18, UiTheme.INK)
	if not _paid.is_empty():
		var k := float(_paid[2])
		var slide := ease(minf(k * 3.0, 1.0), 0.3) * (1.0 - smoothstep(3.3, 4.0, k))
		var t := "+$%s  %s" % [_thousands(int(_paid[0])), "Round won" if bool(_paid[1]) else "Round lost"]
		_text(at + Vector2(0, -16.0 - 10.0 * slide), t, 22, Color(UiTheme.GREEN.lightened(0.45) if bool(_paid[1]) else Color(1.0, 0.85, 0.55), slide), 6, true)
	if float(_note[1]) > 0.0 and not open:
		_text(Vector2(size.x * 0.5, size.y - 150.0), str(_note[0]), 22, Color(1.0, 0.6, 0.5, minf(float(_note[1]) * 3.0, 1.0)), 6, true, 1)


func _draw_menu(me: Node) -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.03, 0.05, 0.55))
	var pw := minf(1220.0, size.x - 60.0)
	var ph := minf(660.0, size.y - 90.0)
	var p := Rect2(Vector2((size.x - pw) * 0.5, (size.y - ph) * 0.5 - 10.0), Vector2(pw, ph))
	draw_style_box(_paper, p)
	var defenders := _bomb().defend()
	# the top: what it is, whose side, the money, the time
	_text(p.position + Vector2(34, 62), "Buy menu", 44, UiTheme.INK, 0, true)
	var side := "Attackers" if me.side != defenders else "Defenders"
	_text(p.position + Vector2(38, 90), "%s  ·  round %d" % [side, _bomb().round_no], 18, PH.SIDE_COLORS[me.side].darkened(0.2) if me.side > 0 else UiTheme.INK_SOFT)
	var money := "$" + _thousands(me.cash)
	var mw := _wide(money, 52, true)
	var tag := Rect2(Vector2(p.end.x - mw - 70.0, p.position.y + 18.0), Vector2(mw + 40.0, 72))
	draw_rect(tag.grow(3.0), UiTheme.INK)
	draw_rect(tag, Color(0.93, 0.98, 0.9))
	_text(tag.position + Vector2(20, 56), money, 52, UiTheme.GREEN, 0, true)
	var left := _bomb().buy_left()
	var clock := "Buy time %d:%02d" % [int(left) / 60, int(left) % 60]
	_text(Vector2(tag.position.x - 24.0, p.position.y + 62.0), clock, 22, UiTheme.RED if left < 6.0 else UiTheme.INK, 0, true, 2)
	# the shelves
	var top := p.position.y + 120.0
	var foot := 104.0
	var cols := BuyMenu.CATS.size()
	var gap := 16.0
	var cw := (pw - 60.0 - gap * (cols - 1)) / cols
	_cards.clear()
	for c in cols:
		var x := p.position.x + 30.0 + c * (cw + gap)
		var head := Rect2(Vector2(x, top), Vector2(cw, 34))
		if _cat == c:
			draw_rect(head.grow(2.0), UiTheme.FLUORO)
		_key(head.position + Vector2(2, 4), str(c + 1), 16)
		_text(head.position + Vector2(36, 25), BuyMenu.CATS[c], 21, UiTheme.INK, 0, true)
		var shelf := _shelf(c)
		var ch := minf(118.0, (ph - 120.0 - 44.0 - foot - 26.0 - 10.0 * 3) / 4.0) # (four fit above the foot)
		for k in shelf.size():
			var i: int = shelf[k]
			var r := Rect2(Vector2(x, top + 44.0 + k * (ch + 10.0)), Vector2(cw, ch))
			_cards[i] = r
			_draw_item(me, i, r, k, defenders)
	# the foot: about the thing under the mouse
	var fr := Rect2(Vector2(p.position.x + 30.0, p.end.y - foot - 14.0), Vector2(pw - 60.0, foot))
	draw_line(fr.position + Vector2(0, -6), Vector2(fr.end.x, fr.position.y - 6), Color(UiTheme.INK, 0.25), 2.0)
	var show := _hover
	if show < 0 and _cat >= 0 and not _shelf(_cat).is_empty():
		show = _shelf(_cat)[0]
	if show >= 0:
		_draw_about(show, fr)
	var hint := "Click, or the number keys (shelf, then thing)  ·  %s or Esc closes" % Net.key_text("buy").to_upper()
	_text(Vector2(fr.end.x, fr.end.y - 4.0), hint, 15, UiTheme.INK_SOFT, 0, false, 2)
	if float(_note[1]) > 0.0:
		_text(Vector2(p.get_center().x, p.position.y + 104.0), str(_note[0]), 24, Color(UiTheme.RED, minf(float(_note[1]) * 3.0, 1.0)), 0, true, 1)


func _draw_item(me: Node, i: int, r: Rect2, k: int, defenders: int) -> void:
	var it: Array = BuyMenu.ITEMS[i]
	var id: String = it[0]
	var cost := BuyMenu.price(me, id, defenders)
	var have := cost < 0
	var can: bool = not have and int(me.cash) >= cost
	var f: Array = _flash.get(i, [])
	if not f.is_empty() and not bool(f[1]): # denied: it shakes
		r.position.x += sin(float(f[0]) * 60.0) * 6.0 * float(f[0]) / SHAKE
	if i == _hover and not have:
		r.position.y -= 3.0
	draw_style_box(_card, r)
	if not f.is_empty() and bool(f[1]):
		draw_rect(r, Color(UiTheme.GREEN, 0.35 * float(f[0]) / 0.6))
	if i == _hover:
		draw_rect(r.grow(1.0), UiTheme.FLUORO, false, 4.0)
	if _cat == int(it[3]):
		_key(r.position + Vector2(8, 8), str(k + 1), 14)
	var gun := int(it[4])
	var pic := Rect2(r.position + Vector2(10, 6), Vector2(r.size.x * 0.66, r.size.y - 30))
	var dim := Color(1, 1, 1, 1.0 if can or have else 0.55)
	if gun >= 0:
		_pic(_pics[gun], pic, dim)
	else:
		var c := pic.get_center()
		match id:
			"vest": _shield(c, pic.size.y * 0.42, Color(0.25, 0.45, 0.75, dim.a))
			"helmet":
				_shield(c + Vector2(-18, 4), pic.size.y * 0.38, Color(0.25, 0.45, 0.75, dim.a))
				_helmet(c + Vector2(22, 0), pic.size.y * 0.34, Color(0.3, 0.36, 0.3, dim.a))
			"frag": _frag(c, pic.size.y * 0.36, dim.a)
			"kit": _kit_icon(c, pic.size.y * 0.4)
	_text(Vector2(r.position.x + 12, r.end.y - 10), str(it[1]), 19, UiTheme.INK if can or have else UiTheme.INK_SOFT, 0, true)
	# the price: a sticker in the corner
	var label := "OWNED" if have and BuyMenu.why_not(me, id, defenders) == "You have it" else ("—" if have else "$" + _thousands(cost))
	if id == "kit" and me.side != defenders:
		label = "Defenders"
	var lw := _wide(label, 19, true) + 18.0
	var tag := Rect2(Vector2(r.end.x - lw - 8.0, r.position.y + 8.0), Vector2(lw, 30))
	draw_rect(tag, UiTheme.INK_SOFT if have else (Color(0.86, 0.96, 0.84) if can else Color(1.0, 0.86, 0.84)))
	_text(tag.position + Vector2(9, 23), label, 19, UiTheme.PAPER if have else (UiTheme.GREEN if can else UiTheme.RED), 0, true)


## The foot of the menu: the thing's line, and for a gun its bars.
func _draw_about(i: int, r: Rect2) -> void:
	var it: Array = BuyMenu.ITEMS[i]
	_text(r.position + Vector2(0, 30), str(it[1]), 28, UiTheme.INK, 0, true)
	_text(r.position + Vector2(0, 58), str(it[5]), 18, UiTheme.INK_SOFT)
	var gun := int(it[4])
	if gun < 0:
		return
	var b := BuyMenu.bars(gun)
	var names := ["Damage", "Fire rate", "Reach", "Legs"]
	var bx := r.position.x + maxf(_wide(str(it[5]), 18), _wide(str(it[1]), 28, true)) + 50.0
	var bw := minf(150.0, (r.end.x - bx - 30.0) / 2.0 - 90.0)
	for k in 4:
		var at := Vector2(bx + (k % 2) * (bw + 110.0), r.position.y + 14.0 + (k / 2) * 30.0)
		_text(at + Vector2(0, 14), names[k], 15, UiTheme.INK_SOFT)
		var bar := Rect2(at + Vector2(78, 3), Vector2(bw, 12))
		draw_rect(bar, Color(UiTheme.INK, 0.15))
		draw_rect(Rect2(bar.position, Vector2(bar.size.x * float(b[k]), bar.size.y)), UiTheme.INK)
	var g := Arsenal.of(gun)
	_text(Vector2(bx, r.position.y + 86.0), "%d rounds  ·  kill pays $%d" % [int(g["mag"]), BuyMenu.kill_pay(gun)], 15, UiTheme.INK_SOFT)
	# the gun itself, big, at the right of the foot (above the line about the keys)
	var room := r.end.x - (bx + 2.0 * (bw + 110.0)) - 10.0
	if room > 120.0 and gun < _pics.size():
		var box := Rect2(Vector2(r.end.x - minf(room, 320.0), r.position.y - 2.0), Vector2(minf(room, 320.0), r.size.y - 30.0))
		_pic(_pics[gun], Rect2(box.position + Vector2(4, 6), box.size), Color(0, 0, 0, 0.18)) # (its shadow)
		_pic(_pics[gun], box)


# ------------------------------------------------------------------ small things

func _text(at: Vector2, t: String, px: int, c: Color, outline := 0, marker := false, align := 0) -> void:
	var f: Font = UiTheme.marker() if marker else UiTheme.body()
	var w := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var p := at - Vector2(w * 0.5 if align == 1 else (w if align == 2 else 0.0), 0)
	if outline > 0:
		draw_string_outline(f, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, px, outline, Color(0, 0, 0, 0.75 * c.a))
	draw_string(f, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, px, c)


func _wide(t: String, px: int, marker := false) -> float:
	return (UiTheme.marker() if marker else UiTheme.body()).get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x


func _key(at: Vector2, t: String, px := 16) -> void:
	var w := _wide(t, px) + 14.0
	draw_style_box(_dymo, Rect2(at, Vector2(w, px + 9.0)))
	_text(at + Vector2(7, px + 2.0), t, px, UiTheme.PAPER)


func _pic(tex: Texture2D, box: Rect2, c := Color.WHITE) -> void:
	if tex == null:
		return
	var k := minf(box.size.x / tex.get_width(), box.size.y / tex.get_height())
	var s := Vector2(tex.get_width(), tex.get_height()) * k
	draw_texture_rect(tex, Rect2(box.get_center() - s * 0.5, s), false, c)


func _thousands(n: int) -> String:
	var s := str(absi(n))
	var out := ""
	while s.length() > 3:
		out = "," + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	return ("-" if n < 0 else "") + s + out


func _shield(c: Vector2, r: float, col: Color) -> void:
	var pts := PackedVector2Array([c + Vector2(-r, -r * 0.9), c + Vector2(0, -r * 1.1), c + Vector2(r, -r * 0.9), c + Vector2(r * 0.9, r * 0.2), c + Vector2(0, r * 1.1), c + Vector2(-r * 0.9, r * 0.2)])
	draw_colored_polygon(pts, col.darkened(0.35))
	var inner := PackedVector2Array()
	for v in pts:
		inner.append(c + (v - c) * 0.78)
	draw_colored_polygon(inner, col)
	draw_line(c + Vector2(0, -r * 0.8), c + Vector2(0, r * 0.8), Color(1, 1, 1, 0.25 * col.a), maxf(r * 0.12, 1.0))


func _helmet(c: Vector2, r: float, col: Color) -> void:
	draw_circle(c, r, col.darkened(0.3))
	draw_circle(c + Vector2(0, r * 0.08), r * 0.86, col)
	draw_rect(Rect2(c + Vector2(-r * 1.2, r * 0.05), Vector2(r * 2.4, r * 0.28)), col.darkened(0.4))
	draw_circle(c + Vector2(-r * 0.35, -r * 0.35), r * 0.18, Color(1, 1, 1, 0.3 * col.a))


func _frag(c: Vector2, r: float, a: float) -> void:
	var body := Color(0.32, 0.38, 0.24, a)
	draw_circle(c + Vector2(0, r * 0.2), r, body.darkened(0.35))
	draw_circle(c + Vector2(0, r * 0.2), r * 0.88, body)
	for k in 3:
		draw_line(c + Vector2(-r * 0.8, r * (-0.35 + k * 0.55)), c + Vector2(r * 0.8, r * (-0.35 + k * 0.55)), Color(0, 0, 0, 0.3 * a), 2.0)
	draw_rect(Rect2(c + Vector2(-r * 0.3, -r * 1.05), Vector2(r * 0.6, r * 0.4)), Color(0.55, 0.55, 0.5, a))
	draw_line(c + Vector2(r * 0.3, -r * 0.95), c + Vector2(r * 0.9, r * 0.1), Color(0.6, 0.6, 0.55, a), maxf(r * 0.16, 2.0))
	draw_arc(c + Vector2(-r * 0.55, -r * 0.95), r * 0.28, 0, TAU, 16, Color(0.75, 0.72, 0.5, a), 2.0)


func _kit_icon(c: Vector2, r: float) -> void:
	draw_rect(Rect2(c - Vector2(r, r * 0.7), Vector2(r * 2.0, r * 1.4)), Color(0.15, 0.15, 0.17))
	draw_rect(Rect2(c - Vector2(r * 0.86, r * 0.56), Vector2(r * 1.72, r * 1.12)), Color(0.25, 0.27, 0.3))
	draw_line(c + Vector2(-r * 0.6, -r * 0.3), c + Vector2(r * 0.6, r * 0.3), Color(0.9, 0.2, 0.15), maxf(r * 0.14, 2.0))
	draw_line(c + Vector2(-r * 0.6, r * 0.3), c + Vector2(r * 0.6, -r * 0.3), Color(0.2, 0.5, 0.95), maxf(r * 0.14, 2.0))
	draw_circle(c, r * 0.18, Color(0.95, 0.8, 0.2))
