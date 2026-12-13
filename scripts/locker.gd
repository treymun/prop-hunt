class_name Locker
extends VBoxContainer
## The Locker page of the Esc menu and the main menu (1.24.0): your level, and what it unlocked to put on.

var _stage: SubViewport
var _holder: Node3D
var _body: HunterBody
var _level: Label
var _bar: ProgressBar
var _next: Label
var _rows := {} # kind -> [Button, ...]
var _shown := ""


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
	_level.label_settings = UiTheme.marker_settings(42)
	col.add_child(_level)
	_bar = ProgressBar.new()
	_bar.custom_minimum_size = Vector2(0, 22)
	_bar.show_percentage = false
	_bar.add_theme_stylebox_override("fill", UiTheme.dymo_box(0, 0, UiTheme.GREEN))
	col.add_child(_bar)
	_next = _text(col, "")
	_text(col, "Every round gives experience: for playing, for each point and for winning.")
	for kind: String in ["hat", "paint", "taunt"]:
		add_child(UiTheme.dymo_label({"hat": "Hat", "paint": "Gun paint", "taunt": "Favourite taunt"}[kind], 15))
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
	visibility_changed.connect(refresh)
	refresh()


func _text(parent: Control, text: String) -> Label:
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", 16)
	l.add_theme_color_override("font_color", UiTheme.INK_SOFT)
	parent.add_child(l)
	return l


func _pick(kind: String, i: int) -> void:
	if Progress.has(kind, i):
		Progress.choose(kind, i)
		Progress.save()
		if kind == "taunt" and i > 0:
			Sfx.play_ui(self, "taunt%d" % (i - 1), -2.0)
		else:
			Sfx.play_ui(self, "ui_click", -3.0)
	refresh()


func refresh() -> void:
	if _level == null or not is_visible_in_tree():
		return
	var at := Progress.at(Progress.xp)
	_level.text = "Level %d" % at[0]
	_bar.max_value = Progress.cost(at[0])
	_bar.value = at[1]
	_bar.tooltip_text = "%d of %d experience" % [at[1], Progress.cost(at[0])]
	var next := Progress.next()
	_next.text = "Everything is unlocked!" if next.is_empty() else "Level %d brings - %s" % [next[0], Progress.title(next)]
	for kind: String in _rows:
		for i in _rows[kind].size():
			var b: Button = _rows[kind][i]
			var mine := Progress.has(kind, i)
			b.text = str(Progress.names(kind)[i]) if mine else "Level %d" % Progress.level_of(kind, i)
			b.tooltip_text = "" if mine else str(Progress.names(kind)[i])
			b.disabled = not mine
			b.set_pressed_no_signal(mine and Progress.chosen(kind) == i)
	_dress()


# ------------------------------------------------------------------ the mirror

func _mirror() -> Control:
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", UiTheme.card("paper", true, 10, 10))
	var box := SubViewportContainer.new()
	box.custom_minimum_size = Vector2(210, 250)
	box.stretch = true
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
	var key := "%d/%d" % [Progress.hat, Progress.paint]
	if key == _shown:
		return
	_shown = key
	if _body == null:
		_body = PropLibrary.make_hunter_visual(0, 0)
		_body.position = Vector3(0, 0, 0)
		_holder.add_child(_body)
	_body.dress_up(Progress.pack())


func _process(delta: float) -> void:
	if _body == null or not is_visible_in_tree():
		return
	_holder.rotation.y += delta * 0.7
	_body.step(minf(delta, 0.05), Vector3.ZERO, false, 0.0, _holder.rotation.y, false)
