class_name Locker
extends VBoxContainer
## The Locker page of the Esc menu and the main menu (1.24.0): your level, and what it unlocked to put on.
## 1.32.0: the rank next to the level, a mirror you can turn with the mouse and hand any gun, a try-on of what is
## still locked (it says when it comes), the disguise puffs, and the records of your career.

var _stage: SubViewport
var _holder: Node3D
var _body: HunterBody
var _level: Label
var _bar: ProgressBar
var _next: Label
var _rows := {} # kind -> [Button, ...]
var _shown := ""
var _own: Array[Dictionary] = [] # the custom classes' controls (1.31.0): {name, gun, side, knack, pic, line}
var _try := {} # (1.32.0) kind -> what is tried on, still locked (not chosen, not saved)
var _try_line: Label
var _records: Label
var _gun := 0 # the gun in the mirror's hands
var _streak_cards: Array[Button] = [] # (1.34.0) the seven score streaks, three of them chosen
var _streak_order: Array = [] # the order they were chosen in (a fourth one replaces the oldest)
var _drag := -10.0 # s since the mirror was last turned by hand (it turns by itself again after a while)


func _init() -> void:
	add_theme_constant_override("separation", 8)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL


func _ready() -> void:
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 18)
	add_child(top)
	if DisplayServer.get_name() != "headless":
		top.add_child(_mirror())
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	col.add_theme_constant_override("separation", 8)
	top.add_child(col)
	_level = Label.new()
	_level.label_settings = UiTheme.marker_settings(42).duplicate() # (its colour follows the rank)
	col.add_child(_level)
	_bar = ProgressBar.new()
	_bar.custom_minimum_size = Vector2(0, 22)
	_bar.show_percentage = false
	_bar.add_theme_stylebox_override("fill", UiTheme.dymo_box(0, 0, UiTheme.GREEN))
	col.add_child(_bar)
	_next = _text(col, "")
	_text(col, "Every round gives experience: for playing, for each point and for winning. Every game pays for its own work too: plants, defuses, time in the room, friends got up.")
	var guns := OptionButton.new()
	guns.custom_minimum_size.y = 34
	for g in Arsenal.COUNT:
		guns.add_item(Arsenal.gun_name(g), g)
	guns.item_selected.connect(func(i: int) -> void:
		_gun = i
		_shown = ""
		if _body != null:
			_body.queue_free()
			_body = null
		_dress())
	guns.tooltip_text = "The gun in the mirror's hands (drag the mirror to turn it)"
	col.add_child(guns)
	_try_line = _text(col, "")
	_try_line.add_theme_color_override("font_color", UiTheme.RED)
	_records = _text(col, "")
	for kind: String in ["hat", "paint", "taunt", "puff"]:
		add_child(UiTheme.dymo_label({"hat": "Hat", "paint": "Gun paint", "taunt": "Favourite taunt", "puff": "Disguise puff"}[kind], 15))
		var flow := HFlowContainer.new()
		flow.add_theme_constant_override("h_separation", 8)
		flow.add_theme_constant_override("v_separation", 8)
		add_child(flow)
		_rows[kind] = []
		for i in Progress.names(kind).size():
			var b := Button.new()
			b.toggle_mode = true
			b.custom_minimum_size = Vector2(128, 38)
			b.pressed.connect(_pick.bind(kind, i))
			flow.add_child(b)
			_rows[kind].append(b)
		if kind == "hat":
			_text(self, "Hunters never see the hat on a hidden prop. Other props do, and everybody does once you are found.")
	_classes()
	_streak_picks()
	visibility_changed.connect(refresh)
	refresh()


# ------------------------------------------------------------------ custom classes (1.31.0)

## Three classes of one's own for Team Deathmatch, Free for All and Hold the Room: a name, a main gun, a sidearm and the knack
## of one of the five classes. They are on the keys 6, 7 and 8 when the match gives classes.
func _classes() -> void:
	add_child(UiTheme.dymo_label("Your own classes", 15))
	_text(self, "Keys 6, 7 and 8 pick them when a match has classes. Each knack is one of the five classes' own.")
	var grid := HFlowContainer.new()
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	add_child(grid)
	for i in Loadouts.CUSTOM:
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", UiTheme.card("paper", true, 12, 10))
		card.custom_minimum_size = Vector2(300, 0)
		grid.add_child(card)
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 5)
		card.add_child(col)
		var head := HBoxContainer.new()
		head.add_theme_constant_override("separation", 8)
		col.add_child(head)
		var key := Label.new()
		key.text = Net.key_text("weapon_%d" % (Loadouts.FIRST_CUSTOM + i + 1))
		key.add_theme_stylebox_override("normal", UiTheme.dymo_box(7, 1))
		key.add_theme_color_override("font_color", UiTheme.PAPER)
		key.add_theme_font_size_override("font_size", 16)
		key.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		head.add_child(key)
		var named := LineEdit.new()
		named.max_length = 16
		named.placeholder_text = "Custom %d" % (i + 1)
		named.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		named.text_changed.connect(func(_t: String) -> void: _store(i))
		head.add_child(named)
		var pic := TextureRect.new()
		pic.custom_minimum_size = Vector2(0, 64)
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		col.add_child(pic)
		var gun := _choice(col, "Main gun")
		for g: int in Loadouts.CUSTOM_GUNS:
			gun.add_item(Arsenal.gun_name(g), g)
		var side := _choice(col, "Sidearm")
		for g: int in Loadouts.SIDEARMS:
			side.add_item(Arsenal.gun_name(g), g)
		var knack := _choice(col, "Knack")
		for k in Loadouts.KNACKS.size():
			knack.add_item("%s (%s)" % [Loadouts.KNACKS[k], Loadouts.NAMES[k]], k)
		var line := Label.new()
		line.add_theme_font_size_override("font_size", 15)
		line.add_theme_color_override("font_color", UiTheme.INK_SOFT)
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		col.add_child(line)
		for b: OptionButton in [gun, side, knack]:
			b.item_selected.connect(func(_k: int) -> void:
				_store(i)
				Sfx.play_ui(self, "ui_click", -3.0))
		_own.append({"name": named, "gun": gun, "side": side, "knack": knack, "pic": pic, "line": line})
	_show_classes()


# ------------------------------------------------------------------ score streaks (1.34.0)

## The three score streaks one takes into Team Deathmatch, Free for All and Hold the Room (never Bomb): points in one life earn them.
func _streak_picks() -> void:
	add_child(UiTheme.dymo_label("Score streaks", 15))
	_text(self, "Pick three. Points in one life (kills, assists, the room) earn them; keys %s, %s and %s call them in, %s the one from a supply drop. Not in Bomb." % [
		Net.key_text("weapon_3"), Net.key_text("weapon_4"), Net.key_text("weapon_5"), Net.key_text("weapon_6")])
	var grid := HFlowContainer.new()
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	add_child(grid)
	_streak_order = Settings.streak_picks.duplicate()
	for s in Streaks.COUNT:
		var b := Button.new()
		b.toggle_mode = true
		b.custom_minimum_size = Vector2(212, 236)
		b.tooltip_text = Streaks.LINES[s]
		b.pressed.connect(_streak_pick.bind(s))
		var box := VBoxContainer.new() # the picture on top, then its name, its price and what it does
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		box.offset_left = 12
		box.offset_right = -12
		box.offset_top = 10
		box.offset_bottom = -10
		box.add_theme_constant_override("separation", 2)
		b.add_child(box)
		var pic := TextureRect.new()
		pic.texture = StreakLook.icon_tex(s)
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pic.custom_minimum_size = Vector2(0, 104)
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(pic)
		for line: Array in [[Streaks.NAMES[s], 19, true], ["%d points" % Streaks.COST[s], 14, false], [Streaks.LINES[s], 13, false]]:
			var l := Label.new()
			l.text = line[0]
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			l.mouse_filter = Control.MOUSE_FILTER_IGNORE
			if line[2]:
				l.label_settings = UiTheme.marker_settings(line[1])
			else:
				l.add_theme_font_size_override("font_size", line[1])
				l.add_theme_color_override("font_color", UiTheme.INK_SOFT if line[1] == 13 else UiTheme.INK)
			box.add_child(l)
		var key := Label.new() # which key it is on, once it is picked
		key.name = "Key"
		key.position = Vector2(8, 6)
		key.size = Vector2(34, 26)
		key.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		key.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		key.add_theme_font_size_override("font_size", 16)
		key.add_theme_color_override("font_color", Color.WHITE)
		var kb := StyleBoxFlat.new()
		kb.bg_color = UiTheme.INK
		kb.set_corner_radius_all(4)
		key.add_theme_stylebox_override("normal", kb)
		key.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(key)
		grid.add_child(b)
		_streak_cards.append(b)
	_show_streaks()


func _streak_pick(s: int) -> void:
	if s in _streak_order:
		if _streak_order.size() <= 3 and _streak_order.size() > 0:
			_streak_order.erase(s) # (one less: the next one clicked fills it)
	else:
		_streak_order.append(s)
		while _streak_order.size() > 3:
			_streak_order.pop_front()
	if Streaks.valid(_streak_order):
		Settings.streak_picks = _streak_order.duplicate()
		Settings.save()
	Sfx.play_ui(self, "ui_click", -3.0)
	_show_streaks()


func _show_streaks() -> void:
	var by_price := _streak_order.duplicate() # (the cheapest is on the first key, as in Streaks.ask)
	by_price.sort_custom(func(x: int, y: int) -> bool: return Streaks.COST[x] < Streaks.COST[y])
	for s in _streak_cards.size():
		var b := _streak_cards[s]
		b.set_pressed_no_signal(s in _streak_order)
		b.modulate = Color.WHITE if s in _streak_order else Color(1, 1, 1, 0.62)
		var key := b.get_node("Key") as Label
		key.visible = s in by_price
		if key.visible:
			key.text = Net.key_text("weapon_%d" % (by_price.find(s) + 3))


func _choice(parent: Control, what: String) -> OptionButton:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	parent.add_child(row)
	var l := Label.new()
	l.text = what
	l.custom_minimum_size.x = 82
	l.add_theme_font_size_override("font_size", 16)
	l.add_theme_color_override("font_color", UiTheme.INK)
	row.add_child(l)
	var b := OptionButton.new()
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.fit_to_longest_item = false
	row.add_child(b)
	return b


func _show_classes() -> void:
	for i in _own.size():
		var c: Array = Settings.custom_classes[i]
		var o: Dictionary = _own[i]
		var named: LineEdit = o.name
		if not named.has_focus():
			named.text = str(c[0])
		for k: String in ["gun", "side", "knack"]:
			var b: OptionButton = o[k]
			b.select(b.get_item_index(int(c[{"gun": 1, "side": 2, "knack": 3}[k]])))
		_describe(i)


func _describe(i: int) -> void:
	var c: Array = Settings.custom_classes[i]
	var o: Dictionary = _own[i]
	var path := "res://assets/art/gun_%d.png" % int(c[1])
	(o.pic as TextureRect).texture = load(path) as Texture2D if ResourceLoader.exists(path) else null
	(o.line as Label).text = "%s + %s.  %s." % [Arsenal.gun_name(int(c[1])), Arsenal.gun_name(int(c[2])), Loadouts.KNACK_LINES[int(c[3])]]


func _store(i: int) -> void:
	var o: Dictionary = _own[i]
	var named := (o.name as LineEdit).text.strip_edges()
	var c := [named if named != "" else "Custom %d" % (i + 1), (o.gun as OptionButton).get_selected_id(),
		(o.side as OptionButton).get_selected_id(), (o.knack as OptionButton).get_selected_id()]
	if not Loadouts.custom_ok(c):
		return
	Settings.custom_classes[i] = c
	Settings.save()
	_describe(i)


func _text(parent: Control, text: String) -> Label:
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", 16)
	l.add_theme_color_override("font_color", UiTheme.INK_SOFT)
	parent.add_child(l)
	return l


func _pick(kind: String, i: int) -> void:
	_try.clear()
	if Progress.has(kind, i):
		Progress.choose(kind, i)
		Progress.save()
	else: # (1.32.0) still locked: try it on, nothing is kept
		_try[kind] = i
	if kind == "taunt" and i > 0:
		Sfx.play_ui(self, "taunt%d" % (i - 1), -2.0)
	else:
		Sfx.play_ui(self, "ui_click", -3.0)
	if kind == "puff" and _body != null and is_instance_valid(_stage):
		Fx.morph_puff(_holder, _holder.global_position + Vector3.UP * 0.2, Vector3(0.8, 1.7, 0.8), i)
	refresh()


func refresh() -> void:
	if _level == null or not is_visible_in_tree():
		return
	var at := Progress.at(Progress.xp)
	_level.text = "Level %d" % at[0]
	_bar.max_value = Progress.cost(at[0])
	_bar.value = at[1]
	_bar.tooltip_text = "%d of %d experience" % [at[1], Progress.cost(at[0])]
	_level.text = "Level %d  ·  %s" % [at[0], Progress.rank_name(at[0])]
	_level.label_settings.font_color = Progress.RANKS[Progress.rank_of(at[0])][2].darkened(0.35)
	var next := Progress.next()
	_next.text = "Everything is unlocked!" if next.is_empty() else "Level %d brings - %s" % [next[0], Progress.title(next)]
	_try_line.text = ""
	for kind: String in _try:
		_try_line.text = "Trying on: %s - unlocks at level %d" % [Progress.names(kind)[int(_try[kind])], Progress.level_of(kind, int(_try[kind]))]
	_try_line.visible = _try_line.text != ""
	_records.text = "Records: " + Progress.record_lines(MapBuilder.map_name, MatchRules.LEVELS)
	for kind: String in _rows:
		for i in _rows[kind].size():
			var b: Button = _rows[kind][i]
			var mine := Progress.has(kind, i)
			b.text = str(Progress.names(kind)[i]) if mine else "%s - level %d" % [Progress.names(kind)[i], Progress.level_of(kind, i)] # (what it is, and when)
			b.tooltip_text = "" if mine else "Unlocks at level %d - press to try it on" % Progress.level_of(kind, i)
			b.modulate = Color.WHITE if mine else Color(1, 1, 1, 0.62)
			b.set_pressed_no_signal((mine and Progress.chosen(kind) == i and not _try.has(kind)) or int(_try.get(kind, -1)) == i)
	_show_classes()
	_dress()


# ------------------------------------------------------------------ the mirror

func _mirror() -> Control:
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", UiTheme.card("paper", true, 10, 10))
	var box := SubViewportContainer.new()
	box.custom_minimum_size = Vector2(210, 250)
	box.stretch = true
	box.mouse_default_cursor_shape = Control.CURSOR_DRAG
	box.gui_input.connect(func(e: InputEvent) -> void: # (1.32.0) turn it by hand
		if e is InputEventMouseMotion and (e as InputEventMouseMotion).button_mask & MOUSE_BUTTON_MASK_LEFT and _holder != null:
			_holder.rotation.y += (e as InputEventMouseMotion).relative.x * 0.012
			_drag = 0.0)
	frame.add_child(box)
	_stage = SubViewport.new()
	_stage.own_world_3d = true
	_stage.msaa_3d = Viewport.MSAA_4X
	_stage.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	box.add_child(_stage)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.36, 0.56, 0.66)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.8, 0.86, 1.0)
	env.environment.ambient_light_energy = 0.75
	_stage.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-38, -32, 0)
	sun.light_energy = 1.3
	_stage.add_child(sun)
	var rim := DirectionalLight3D.new()
	rim.rotation_degrees = Vector3(-20, 150, 0)
	rim.light_energy = 0.5
	_stage.add_child(rim)
	_holder = Node3D.new()
	_stage.add_child(_holder)
	var cam := Camera3D.new()
	cam.fov = 30.0
	cam.position = Vector3(0, 1.5, 2.25)
	cam.rotation_degrees.x = -3.0
	_stage.add_child(cam)
	return frame


func _dress() -> void:
	if _holder == null:
		return
	var hat := int(_try.get("hat", Progress.hat))
	var paint := int(_try.get("paint", Progress.paint))
	var key := "%d/%d/%d" % [hat, paint, _gun]
	if key == _shown:
		return
	_shown = key
	if _body == null:
		_body = PropLibrary.make_hunter_visual(0, _gun)
		_body.position = Vector3(0, 0, 0)
		_holder.add_child(_body)
	_body.dress_up(Progress.level() + hat * 100 + paint * 10000)


func _process(delta: float) -> void:
	if _body == null or not is_visible_in_tree():
		return
	_drag += delta
	if _drag > 3.0:
		_holder.rotation.y += delta * 0.7
	_body.step(minf(delta, 0.05), Vector3.ZERO, false, 0.0, _holder.rotation.y, false)
