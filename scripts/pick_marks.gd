class_name PickMarks
extends Control
## For a prop player (1.26.0): a dot on everything close by that they can turn into, and a tag on the one the key
## would take right now, with what it is, how much health it gives and how many more like it stand around.
## PropPick decides which one that is and draws its outline.

const DOT := Color(0.72, 1.0, 0.74)
const APART := 26.0 # px: a second dot on the same kind of thing nearer than this is left out

var on := false # the HUD says so: alive, a prop, nothing else on the screen
var player: Node = null

var _tag: PanelContainer
var _key: Label
var _name: Label
var _facts: Label
var _wheel: Label
var _shown := 0.0 # 0..1: how much of the tag is there
var _at := Vector2.INF
var _glow := {} # node -> [how bright its dot is now, where on it (from its foot), how big]
var _drawn := false
var _said := ""


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_tag = PanelContainer.new()
	_tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tag.add_theme_stylebox_override("panel", UiTheme.card("paper", true, 12, 7))
	_tag.visible = false
	add_child(_tag)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 11)
	_tag.add_child(row)
	_key = UiTheme.dymo_label("E", 24, UiTheme.GREEN)
	_key.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_key)
	var lines := VBoxContainer.new()
	lines.add_theme_constant_override("separation", -3)
	row.add_child(lines)
	_name = Label.new()
	_name.label_settings = UiTheme.marker_settings(21)
	lines.add_child(_name)
	_facts = Label.new()
	_facts.add_theme_font_size_override("font_size", 17)
	lines.add_child(_facts)
	_wheel = Label.new()
	_wheel.add_theme_font_size_override("font_size", 15)
	_wheel.add_theme_color_override("font_color", UiTheme.INK_SOFT)
	lines.add_child(_wheel)


func _process(delta: float) -> void:
	var p: PropPick = player.pick if on and player != null and is_instance_valid(player) else null
	if p != null and not p.can_pick():
		p = null
	var want := {}
	if p != null:
		_place_dots(p, want)
	for n: Variant in _glow.keys():
		if not is_instance_valid(n):
			_glow.erase(n)
			continue
		var g: Array = _glow[n]
		g[0] = move_toward(float(g[0]), float(want[n][0]) if want.has(n) else 0.0, delta * 5.0)
		if want.has(n):
			g[1] = (g[1] as Vector3).lerp(want[n][1], 1.0 - exp(-delta * 10.0))
			g[2] = lerpf(g[2], want[n][2], 1.0 - exp(-delta * 10.0))
		elif g[0] <= 0.0:
			_glow.erase(n)
	for n: Variant in want:
		if not _glow.has(n):
			_glow[n] = [0.0, want[n][1], want[n][2]]
	_place_tag(p, delta)
	var busy := p != null or not _glow.is_empty()
	if busy or _drawn:
		queue_redraw()
	_drawn = busy


func _place_dots(p: PropPick, want: Dictionary) -> void:
	var cam: Camera3D = player.camera
	var taken := []
	for e: Array in p.dots:
		if not is_instance_valid(e[0]) or e[0] == p.target:
			continue
		var n: Node3D = e[0]
		var at: Vector3 = n.global_position + e[2]
		if cam.is_position_behind(at):
			continue
		var s := cam.unproject_position(at)
		var id := PickRank.id_of(n)
		if taken.any(func(t: Array) -> bool: return t[0] == id and (t[1] as Vector2).distance_to(s) < APART):
			continue
		taken.append([id, s])
		var close: bool = e[3]
		want[n] = [(1.0 - 0.5 * smoothstep(8.0, PropPick.DOT_CONE, float(e[1]))) * p.awake * (1.0 if close else 0.5), e[2], 1.0 if close else 0.62]


func _place_tag(p: PropPick, delta: float) -> void:
	var n: Node3D = p.target if p != null else null
	if n != null and is_instance_valid(n):
		_write(p)
		var r := _box(n)
		_tag.reset_size()
		var sz := _tag.size
		var area := size
		var to := Vector2(r.get_center().x - sz.x * 0.5, r.position.y - sz.y - 20.0)
		if to.y < 120.0: # (the clock is up there)
			to.y = r.end.y + 20.0
		if to.y + sz.y > area.y - 130.0: # fills the screen: beside the crosshair
			to = area * 0.5 + Vector2(-sz.x * 0.5, 46.0)
		to.x = clampf(to.x, 24.0, area.x - sz.x - 24.0)
		_at = to if not _at.is_finite() or _shown <= 0.05 else _at.lerp(to, 1.0 - exp(-delta * 22.0))
		_tag.position = _at.round()
	_shown = move_toward(_shown, p.awake if n != null else 0.0, delta * 8.0)
	_tag.visible = _shown > 0.01
	_tag.modulate.a = _shown


func _write(p: PropPick) -> void:
	var me: Node = player
	var same: bool = p.target_id == me.current_form()
	_key.text = Net.key_text("use").to_upper()
	_key.modulate.a = 1.0 if p.room and not p.far and (same or me._disguise_cd <= 0.0) else 0.4
	_name.text = PropLibrary.prop_name(p.target_id)
	var ink := UiTheme.INK_SOFT
	if p.far:
		_facts.text = "walk closer to become it"
	elif same:
		_facts.text = "that is you already - face the same way"
	elif not p.room:
		_facts.text = "no room for it here"
		ink = UiTheme.RED
	else:
		_facts.text = "%d health  ·  %s" % [me._game().prop_health(p.target_id),
			"the only one around here" if p.twins == 0 else "%d more around here" % p.twins]
		if p.twins == 0:
			ink = UiTheme.RED
	_facts.add_theme_color_override("font_color", ink)
	_wheel.visible = p.others > 0
	_wheel.text = "mouse wheel: %d more %s here" % [p.others, "kind" if p.others == 1 else "kinds"]
	if Net.args.has("pick-log") and _said != _name.text + _facts.text: # test hook
		_said = _name.text + _facts.text
		print("[PH] %s: pick: %s (%s, %d other kinds)" % [Net.local_name, _name.text, _facts.text, p.others])


## Where the thing is on the screen.
func _box(n: Node3D) -> Rect2:
	var cam: Camera3D = player.camera
	var half := PropLibrary.size(PickRank.id_of(n)) * 0.5
	var r := Rect2()
	var first := true
	for i in 8:
		var c := n.global_transform * Vector3(half.x if i & 1 else -half.x, half.y * 2.0 if i & 2 else 0.0, half.z if i & 4 else -half.z)
		if cam.is_position_behind(c):
			return Rect2(Vector2.ZERO, size)
		var s := cam.unproject_position(c)
		if first:
			r = Rect2(s, Vector2.ZERO)
			first = false
		else:
			r = r.expand(s)
	return r


func _draw() -> void:
	if on and player != null and is_instance_valid(player) and player.pick != null and player.pick.can_pick():
		var c := (size * 0.5).round()
		var a: float = lerpf(0.35, 1.0, player.pick.awake)
		draw_circle(c, 3.4, Color(0, 0, 0, 0.5 * a), true, -1.0, true)
		draw_circle(c, 2.0, Color(1, 1, 1, a), true, -1.0, true)
	if player == null or not is_instance_valid(player) or player.camera == null:
		return
	var cam: Camera3D = player.camera
	var big := clampf(size.y / 1080.0, 0.8, 2.0)
	for n: Variant in _glow:
		if not is_instance_valid(n) or float(_glow[n][0]) <= 0.01:
			continue
		var at: Vector3 = n.global_position + _glow[n][1]
		if cam.is_position_behind(at):
			continue
		var s := cam.unproject_position(at)
		var a := float(_glow[n][0])
		var r: float = _glow[n][2] * big
		draw_circle(s, 6.5 * r, Color(0.03, 0.09, 0.04, 0.5 * a), true, -1.0, true)
		draw_circle(s, 4.2 * r, Color(DOT, 0.95 * a), true, -1.0, true)
