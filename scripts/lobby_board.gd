class_name LobbyBoard
extends PanelContainer
## HUD, in the lobby (1.29.0): the list on the left, who is here, who is ready and who hunts in the next round, with
## the next round's rules under it. What it shows comes from LobbyDesk. `Strip` is the piece of tape at the bottom that
## says what happens next and which key does what.

const NAME_WIDE := 206.0
const ROWS := 8 # more players go into a second column
const TICK := 26.0

var game: Node
var _count: Label
var _all_ready := false
var _grid: HBoxContainer
var _cols: Array[VBoxContainer] = []
var _rows: Array[Row] = []
var _hunt: Label # "You hunt next!" (the others have their tag in the list)
var _facts: Label
var _address: Label # the host's screen: what friends type to join (1.32.0)
var _shown: Array = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_stylebox_override("panel", UiTheme.card("paper_tape", true, 20, 16))
	var col := MomentCards._column(self, 6)
	var head := HBoxContainer.new()
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(head)
	var t := MomentCards._marker(head, 26, UiTheme.RED)
	t.text = "Who's here"
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_count = UiTheme.dymo_label("", 17, UiTheme.DYMO, Control.SIZE_SHRINK_END)
	_count.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(_count)
	_grid = HBoxContainer.new()
	_grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_grid.add_theme_constant_override("separation", 18)
	col.add_child(_grid)
	for i in 2:
		var c := VBoxContainer.new()
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		c.add_theme_constant_override("separation", 3)
		c.visible = i == 0
		_grid.add_child(c)
		_cols.append(c)
	col.add_child(UiTheme.scribble(250, Color(UiTheme.INK, 0.35), 10))
	_hunt = MomentCards._marker(col, 21, UiTheme.RED)
	_hunt.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_hunt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_facts = MomentCards._body(col, 18, UiTheme.INK_SOFT)
	_facts.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_facts.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_address = UiTheme.dymo_label("", 16, UiTheme.DYMO, Control.SIZE_SHRINK_BEGIN)
	_address.visible = false
	col.add_child(_address)


## `talking`: name -> how loud, the people whose voice is heard right now.
func update(facts: String, talking: Dictionary) -> void:
	var desk: LobbyDesk = game.lobby
	var here := []
	for id: int in Net.players:
		here.append(id)
	var list: Array = here
	if Net.args.has("hold-lobby"): # screenshots: a full lobby
		list = range(here.size(), clampi(int(Net.args["hold-lobby"]), here.size(), PH.MAX_PLAYERS)).map(func(i: int) -> int: return -i)
		list = here + list
	while _rows.size() < list.size():
		var r := Row.new()
		_rows.append(r)
		_cols[0].add_child(r)
	for i in _rows.size():
		_rows[i].visible = i < list.size()
		var c := _cols[1] if list.size() > ROWS and i >= ceili(list.size() / 2.0) else _cols[0]
		if _rows[i].get_parent() != c:
			_rows[i].reparent(c, false)
	_cols[1].visible = list.size() > ROWS
	for i in list.size():
		var id: int = list[i]
		if id <= 0:
			_rows[i].update(["Scary Moose", "Bot Ada", "Player With A Name", "Jo", "Grumpy Toaster"][i % 5] + " %d" % i, "", i % 4, i % 4 == Row.LOADING, i % 5 == 3, false, 0.0)
			continue
		var p: Node = game.get_player(id)
		var who := Net.player_name(id)
		var loading := p == null or desk.is_loading(id)
		var state := Row.AWAY if p != null and p.away else Row.READY if desk.is_ready(id) else Row.LOADING if loading else Row.OPEN
		var tag := "host" if id == 1 else "runs the match" if id == game.lobby_host else ""
		var mine := id == multiplayer.get_unique_id()
		_rows[i].update(who, tag, state, loading, desk.hunts_next(id), mine, float(talking.get("You" if mine else who, 0.0)))
	var n: Array = desk.count()
	_count.text = "%d of %d ready" % n
	var all: bool = n[0] > 0 and n[0] == n[1]
	if all != _all_ready:
		_all_ready = all
		_count.add_theme_stylebox_override("normal", UiTheme.dymo_box(10, 2, UiTheme.GREEN if all else UiTheme.DYMO))
	var hunt := next_hunters(game)
	_hunt.visible = hunt[0] == "" and hunt[1] != ""
	_hunt.text = hunt[1]
	_facts.text = facts + ("\n" if facts != "" else "") + "While you wait: %s fires a harmless test shot (ring the bells!), %s taunts." % [
		Net.key_text("shoot"), Net.key_text("taunt")] # (1.32.0, LobbyFun)
	var host_here: bool = multiplayer.is_server() and not Net.dedicated and not Net.joining_official and Net.host_port > 0
	if host_here and _address.text == "":
		var ip := join_address()
		_address.text = ("Friends join: %s  port %d" % [ip, Net.host_port]) if ip != "" else "Friends join on port %d" % Net.host_port
		print("[PH] %s: lobby shows the join address" % Net.local_name)
	_address.visible = host_here
	var fits := get_combined_minimum_size() # (a panel grows with its text by itself, but never gets smaller again)
	if size != fits:
		size = fits
	if desk.board["hunters"] != _shown:
		_shown = desk.board["hunters"]
		if not _shown.is_empty():
			print("[PH] %s: next hunters on screen: %s" % [Net.local_name,
				", ".join(_shown.map(func(id: int) -> String: return Net.player_name(id)))])


## This PC's address in its home network (192.168.x.x and the like), "" if it has none.
static func join_address() -> String:
	var best := ""
	for a: String in IP.get_local_addresses():
		if a.contains(":") or a.begins_with("127.") or a.begins_with("169.254."):
			continue
		var b := a.split(".")
		var home := a.begins_with("192.168.") or a.begins_with("10.") or (b[0] == "172" and int(b[1]) >= 16 and int(b[1]) <= 31)
		if home and (best == "" or a.begins_with("192.168.")):
			best = a
	return best


## Who hunts in the next round, for this screen: [tag, names], or ["", "You hunt next! ..."]; ["", ""] = not chosen yet.
static func next_hunters(g: Node) -> Array:
	var names: Array[String] = []
	var me := false
	for id: int in g.lobby.board["hunters"]:
		if id == g.multiplayer.get_unique_id():
			me = true
		else:
			names.append(Net.player_name(id))
	if me:
		return ["", "You hunt next!" + ("" if names.is_empty() else " With %s." % ", ".join(names))]
	return ["" if names.is_empty() else "Next hunter" if names.size() == 1 else "Next hunters", ", ".join(names)]


## One player: a box to tick, the name, and at the end what there is to say about them.
class Row extends PanelContainer:
	enum { OPEN, READY, LOADING, AWAY }
	var _tick := Tick.new()
	var _name: Label
	var _tag: Label
	var _state: Label
	var _hunts: Label
	var _was := []

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		custom_minimum_size = Vector2(LobbyBoard.TICK + LobbyBoard.NAME_WIDE + 112.0, 30)
		add_theme_stylebox_override("panel", StyleBoxEmpty.new())
		var row := HBoxContainer.new()
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_theme_constant_override("separation", 8)
		add_child(row)
		_tick.custom_minimum_size = Vector2(LobbyBoard.TICK, LobbyBoard.TICK)
		_tick.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(_tick)
		_name = MomentCards._body(row, 22, UiTheme.INK)
		_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		_name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		_name.clip_text = true
		_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_tag = MomentCards._body(row, 16, UiTheme.INK_SOFT)
		_state = MomentCards._body(row, 18, UiTheme.INK_SOFT)
		_hunts = UiTheme.dymo_label("hunts next", 13, UiTheme.RED)
		_hunts.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(_hunts)

	## `loading`: their map is not there yet (who pressed the key before that has a tick all the same).
	func update(who: String, tag: String, state: int, loading: bool, hunts: bool, mine: bool, loud: float) -> void:
		_tick.loud = loud
		var now := [who, tag, state, loading, hunts, mine]
		if now == _was:
			return
		var ticked: bool = not _was.is_empty() and _was[0] == who and _was[2] != READY and state == READY
		_was = now
		_name.text = who
		_name.modulate.a = 0.5 if state == AWAY else 1.0
		_state.text = "away" if state == AWAY else "loading..." if loading else ""
		_state.visible = _state.text != "" and not hunts # (there is room for one thing)
		_tag.text = tag
		_tag.visible = tag != "" and not hunts and not _state.visible
		_hunts.visible = hunts
		_tick.mine = mine
		_tick.set_state(state, ticked)


## A box drawn with a marker; the tick is written into it stroke by stroke. Next to it waves while its player talks.
class Tick extends Control:
	var mine := false
	var loud := 0.0
	var _state := 0
	var _t := 1.0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func set_state(state: int, written: bool) -> void:
		_state = state
		_t = 0.0 if written else 1.0
		queue_redraw()

	func _process(delta: float) -> void:
		if _t < 1.0 or _state == Row.LOADING or loud > 0.0:
			_t = minf(_t + delta * 4.5, 1.0)
			queue_redraw()

	func _draw() -> void:
		var r := Rect2(Vector2(3, 4), Vector2(19, 18))
		if mine: # our own line, under a yellow marker
			draw_rect(Rect2(Vector2(-6, -1), Vector2(LobbyBoard.TICK + LobbyBoard.NAME_WIDE + 120.0, 29)), Color(UiTheme.FLUORO, 0.42))
		if _state == Row.LOADING:
			var a := Time.get_ticks_msec() * 0.006
			draw_arc(r.get_center(), 7.5, a, a + 4.2, 18, UiTheme.INK_SOFT, 2.6, true)
			return
		var ink := Color(UiTheme.INK, 0.35 if _state == Row.AWAY else 0.8)
		var box := PackedVector2Array([r.position + Vector2(0, 1), r.position + Vector2(r.size.x + 1, 0), r.end + Vector2(0, 1),
			r.position + Vector2(-1, r.size.y), r.position + Vector2(0, -1)])
		draw_polyline(box, ink, 2.0, true)
		if _state == Row.READY:
			var pts := [Vector2(4, 12), Vector2(11, 21), Vector2(27, -1)]
			var first := clampf(_t / 0.35, 0.0, 1.0)
			draw_line(pts[0], pts[0].lerp(pts[1], first), UiTheme.GREEN, 4.6, true)
			if _t > 0.35:
				draw_line(pts[1], pts[1].lerp(pts[2], (_t - 0.35) / 0.65), UiTheme.GREEN, 4.0, true)
				draw_circle(pts[1], 2.3, UiTheme.GREEN)
		if loud > 0.0:
			for k in 3:
				draw_arc(Vector2(LobbyBoard.TICK + LobbyBoard.NAME_WIDE + 96.0, 13), 4.0 + k * 4.5, -0.75, 0.75, 10,
					Color(UiTheme.GREEN, 0.95 if loud > 0.06 + k * 0.22 else 0.18), 2.4, true)


## The tape at the bottom: what happens next, and under it a key and what it does.
class Strip extends PanelContainer:
	var game: Node
	var _head: Label
	var _line: HBoxContainer
	var _key: Label
	var _text: Label
	var _extra: Label
	var _last := -1
	var _logged := ""

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_theme_stylebox_override("panel", UiTheme.card("paper_tape", true, 34, 12))
		set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
		grow_horizontal = Control.GROW_DIRECTION_BOTH
		grow_vertical = Control.GROW_DIRECTION_BEGIN
		var col := MomentCards._column(self, 4)
		_head = MomentCards._marker(col, 34, UiTheme.INK)
		_line = HBoxContainer.new()
		_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_line.alignment = BoxContainer.ALIGNMENT_CENTER
		_line.add_theme_constant_override("separation", 10)
		col.add_child(_line)
		_key = UiTheme.dymo_label("Enter", 20, UiTheme.RED)
		_line.add_child(_key)
		_text = MomentCards._body(_line, 23, UiTheme.INK)
		_extra = MomentCards._body(col, 18, UiTheme.INK_SOFT)

	## `extra`: one more line ("" = none), `results`: the match is over, its board is above.
	func update(extra: String, results := false) -> void:
		var says := words(game, results)
		_head.text = says[0]
		_head.visible = says[0] != ""
		_head.label_settings.font_size = 34 if not results else 26
		_key.visible = says[1] != ""
		_key.text = str(says[1]).to_upper()
		_text.text = says[2]
		_line.visible = says[2] != ""
		_extra.text = extra
		_extra.visible = extra != ""
		offset_left = 0.0 # (both ways from the middle of the screen, whatever it says)
		offset_right = 0.0
		offset_bottom = -46.0 if not results else -14.0
		offset_top = offset_bottom
		var sec := ceili(game.time_left) if not results and game.lobby.board["why"] in [LobbyDesk.Why.COUNT, LobbyDesk.Why.READY] else -1
		_head.label_settings.font_color = UiTheme.RED if sec > 0 and sec <= 3 else UiTheme.INK
		if sec != _last:
			if sec > 0 and sec <= 3 and is_visible_in_tree():
				Sfx.play_ui(self, "tick", -6.0)
				pivot_offset = size * 0.5
				var t := create_tween()
				t.tween_property(self, "scale", Vector2.ONE, 0.25).from(Vector2(1.05, 1.05)).set_ease(Tween.EASE_OUT)
			_last = sec
		var line := "%s | %s %s" % says
		if sec <= 0 and line != _logged:
			print("[PH] %s: lobby says: %s" % [Net.local_name, line])
		_logged = line if sec <= 0 else ""

	## [what happens next, key, what the key does] for this player right now.
	static func words(g: Node, results := false) -> Array:
		var desk: LobbyDesk = g.lobby
		var key := Net.key_text("start_round")
		var me: int = g.multiplayer.get_unique_id()
		var ready := desk.is_ready(me)
		if results:
			return ["", key, "you're ready  ·  press again to take it back" if ready else "ready for the next match  ·  %d of %d are" % desk.count()]
		var runs: bool = g.match_host.mine()
		var why: int = desk.board["why"]
		if why == LobbyDesk.Why.FEW:
			return ["%s needs %d players" % ["A round" if g.mode == 0 else PH.MODE_NAMES[g.mode], g.least()], "",
				"Esc > Match adds practice bots, or wait for friends" if g.match_host.mine_all() else "Wait for somebody to join"]
		var sec := ceili(g.time_left)
		var missing := desk.missing()
		var head := ""
		match why:
			LobbyDesk.Why.BUILD:
				head = "Waiting for %s to load" % (Net.player_name(1) if Net.players.has(1) else "the server") \
					if g.map_is_built() and not g.multiplayer.is_server() else "The map is being set up..."
			LobbyDesk.Why.COUNT:
				head = "Round starts in %d" % sec if sec > 0 else "The round is about to start"
			LobbyDesk.Why.READY:
				head = "Everybody is ready: %d" % sec if sec > 0 else "Everybody is ready"
			LobbyDesk.Why.HOLD:
				head = "%s is changing the match" % Net.player_name(int(desk.board.get("by", 0)))
			LobbyDesk.Why.MAPS:
				var slow: Array = (desk.board["loading"] as Array).filter(func(id: int) -> bool: return id != me)
				head = "Waiting for %s to load" % (Net.player_name(slow[0]) if slow.size() == 1 else "%d players" % slow.size() if slow.size() > 1 else "everybody")
			_:
				var who := missing.map(func(p: Node) -> String: return p.display_name)
				if not ready:
					who.append("you")
				var last: String = who.pop_back() if not who.is_empty() else ""
				head = "Waiting for " + (last if who.is_empty() else "%s and %s" % [", ".join(who), last])
				if runs and not ready:
					head = "Start when you like"
				elif last == "":
					head = "Everybody is ready"
				elif who.size() > 2 or head.length() > 46:
					head = "Waiting for %d players to be ready" % (who.size() + 1)
		var alone: bool = g.all_players().all(func(p: Node) -> bool: return p.peer_id == me or BotLauncher.is_bot_name(p.display_name))
		if runs and (ready or alone):
			return [head, key, "start now" if alone else "start now, for everybody"]
		if runs:
			return [head, key, "I'm ready  ·  twice: start for everybody"]
		return [head, key, "you're ready  ·  press again to take it back" if ready else "I'm ready"]
