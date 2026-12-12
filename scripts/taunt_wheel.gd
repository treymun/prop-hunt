extends Control
## The taunt wheel (1.17.0), drawn while a prop holds the taunt key: three price tags around the
## crosshair - small (left), medium (top), big (right) - with their points and how loud they are.
## 1.23.0: each tag shows your own prop doing that taunt (Clip), so you pick a dance, not a word.
## The mouse (or 1/2/3) picks one; releasing the key taunts. While the last taunt cools down the
## centre shows how long is left. The choosing itself is in player.gd (_taunt_wheel_input).

const OFFSETS := [Vector2(-250, -40), Vector2(0, -190), Vector2(250, -40)]
const CLIP := Vector2(156, 104)
const LOUDNESS := ["quiet", "louder", "loudest"]

var game: Node
var _tags: Array = [] # [PanelContainer, title Label, sub Label, Clip]
var _centre: Label
var _shown := false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for i in PH.TAUNT_TIERS.size():
		var t: Dictionary = PH.TAUNT_TIERS[i]
		var card := PanelContainer.new()
		card.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(card)
		var box := VBoxContainer.new()
		box.add_theme_constant_override("separation", -2)
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(box)
		var clip := Clip.new()
		clip.build(i)
		box.add_child(clip)
		var title := Label.new()
		title.text = "%d  %s  +%d" % [i + 1, str(t["name"]).to_upper(), int(t["points"])]
		title.add_theme_font_override("font", UiTheme.marker())
		title.add_theme_font_size_override("font_size", 26)
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(title)
		var sub := Label.new()
		sub.text = "%s  -  %s" % [LOUDNESS[i], PH.plural(int(t["sounds"]), "sound")]
		sub.add_theme_font_size_override("font_size", 16)
		sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(sub)
		_tags.append([card, title, sub, clip])
	_centre = Label.new()
	_centre.label_settings = UiTheme.marker_settings(22, UiTheme.PAPER, 6, UiTheme.INK)
	_centre.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_centre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_centre)
	visible = false


func _process(_delta: float) -> void:
	var me: Node = game.local_player() if game else null
	var open: bool = me != null and me.taunt_wheel_open
	if open != _shown:
		_shown = open
		visible = open
		for t: Array in _tags:
			(t[3] as Clip).show_prop(me.current_form() if open else -1, game, game.tin_label(me.peer_id, me.current_form()))
		if open:
			print("[PH] %s: taunt wheel open" % Net.local_name)
	if not open:
		return
	var vp := get_viewport_rect().size
	var mid := vp * 0.5
	var cd: float = me.taunt_cooldown_left()
	for i in _tags.size():
		var card: PanelContainer = _tags[i][0]
		var picked: bool = i == me.taunt_pick
		(_tags[i][3] as Clip).modulate = Color.WHITE if cd <= 0.0 else Color(1, 1, 1, 0.55)
		card.add_theme_stylebox_override("panel", UiTheme.card("sticker" if picked else "paper", true, 16, 8))
		for l: Label in [_tags[i][1], _tags[i][2]]:
			l.add_theme_color_override("font_color", UiTheme.INK if cd <= 0.0 else UiTheme.INK_SOFT)
		card.scale = Vector2.ONE * (1.12 if picked else 1.0)
		var sz := card.get_combined_minimum_size()
		card.size = sz
		card.pivot_offset = sz * 0.5
		card.position = mid + (OFFSETS[i] as Vector2) - sz * 0.5
	_centre.text = ("Ready in %.1f s" % cd) if cd > 0.0 else "Release to taunt"
	_centre.size = Vector2(320, 40)
	_centre.position = mid + Vector2(-160, 46)


## A small moving picture of the prop doing one taunt, over and over, in a world of its own.
class Clip extends SubViewportContainer:
	var _tier := 0
	var _stage: Node3D
	var _cam: Camera3D
	var _anim: PropAnim
	var _wait := 0.0
	var _vp: SubViewport

	func build(tier: int) -> void:
		_tier = tier
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		custom_minimum_size = CLIP
		stretch = true
		_vp = SubViewport.new()
		_vp.own_world_3d = true
		_vp.transparent_bg = true
		_vp.msaa_3d = Viewport.MSAA_4X
		_vp.handle_input_locally = false
		_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
		add_child(_vp)
		_stage = Node3D.new()
		_vp.add_child(_stage)
		var we := WorldEnvironment.new()
		var env := Environment.new()
		env.background_mode = Environment.BG_COLOR
		env.background_color = Color(0, 0, 0, 0)
		env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		env.ambient_light_color = Color(0.95, 0.96, 1.0)
		env.ambient_light_energy = 0.7
		env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
		we.environment = env
		_stage.add_child(we)
		var sun := DirectionalLight3D.new()
		sun.rotation_degrees = Vector3(-38, 34, 0)
		sun.light_energy = 1.35
		_stage.add_child(sun)
		_cam = Camera3D.new()
		_cam.fov = 26.0
		_stage.add_child(_cam)

	## -1 = put it away.
	func show_prop(form: int, game: Node, label := 0) -> void:
		if form < 0 or DisplayServer.get_name() == "headless":
			_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
			return
		_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		if _anim == null or _anim.form != form or _anim.label != label:
			if _anim != null:
				_anim.get_parent().queue_free()
			var turn := Node3D.new() # a little from the side, the way you see things lying about
			_anim = PropAnim.new()
			_anim.setup(form, game, label)
			_anim.floats = false
			turn.rotation.y = 0.5
			turn.add_child(_anim)
			_stage.add_child(turn)
			var s := _anim.size
			var tall := s.y * 1.06 + 0.2 # room for the hops
			var wide := Vector2(s.x, s.z).length() + 0.1
			var half := tan(deg_to_rad(_cam.fov * 0.5))
			var far := maxf(tall * 0.5, wide * 0.5 * CLIP.y / CLIP.x) / half * 0.94 + wide * 0.3
			_cam.position = Vector3(0, tall * 0.48 + far * 0.2, far * 0.98)
			_cam.look_at_from_position(_cam.position, Vector3(0, tall * 0.48, 0))
		_wait = 0.12 * _tier # not all three in step

	func _process(delta: float) -> void:
		if _anim == null or not is_visible_in_tree():
			return
		_anim.step(minf(delta, 0.05), Vector3.ZERO, false, 0.0, 0.0)
		_wait -= delta
		if _wait <= 0.0:
			_anim.dance(_tier)
			_wait = float(PropAnim.DANCE_TIME[_tier]) + 0.45
