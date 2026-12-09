extends CanvasLayer
## On-screen UI, rebuilt from game state every frame. Built in code.

var game: Node

var _top: Label
var _sub: Label
var _motd: Label # host's message of the day in the lobby
var _rounds_seen := 0 # rounds this peer has been in, for the new-player hint (first 2)
var _last_seen_round := -1
var _hint_logged := false
var _center: Label
var _new_hint: Label # "New here?" lobby hint for a player's first two rounds
var _info: Label
var _roster: Label
var _board_root: CenterContainer
var _board_rows: VBoxContainer
var _board_row_nodes := {} # peer id -> PanelContainer
var _board_row_labels := {} # peer id -> {bar, alive, name, host, you, team, score, finds, deaths, taunts, ping, style}
var _board_refresh_ms := 0
var _awards_root: VBoxContainer
var _awards_cards: HBoxContainer
var _awards: Array = []
var _death_label: Label
var _intro: Label
var _intro_left := 0.0
var _intro_phase := -1
var _cross: Label
var _cross_color := "" # last applied preset, so the label only restyles when the Esc menu changes it
var _cross_size := -1.0
var _fps: Label # optional FPS counter (Settings.show_fps)
var _scope: ColorRect # sniper scope overlay (black ring, reticle, mil dots)
const SCOPE_SHADER := """
shader_type canvas_item;
void fragment() {
	float aspect = SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x;
	vec2 uv = UV * 2.0 - 1.0;
	uv.x *= aspect;
	float d = length(uv);
	float r = 0.94;
	float outside = smoothstep(r - 0.004, r + 0.004, d);
	float ax = abs(uv.x);
	float ay = abs(uv.y);
	// thin lines in the middle, thick posts towards the edge, a small gap at the centre
	float v = step(ax, ay > 0.45 ? 0.011 : 0.0016) * step(0.035, ay);
	float h = step(ay, ax > 0.45 ? 0.011 : 0.0016) * step(0.035, ax);
	float lines = max(v, h);
	float dots = 0.0;
	for (int i = 1; i <= 4; i++) {
		float k = float(i) * 0.09;
		dots = max(dots, 1.0 - step(0.0075, length(uv - vec2(k, 0.0))));
		dots = max(dots, 1.0 - step(0.0075, length(uv + vec2(k, 0.0))));
		dots = max(dots, 1.0 - step(0.0075, length(uv - vec2(0.0, k))));
		dots = max(dots, 1.0 - step(0.0075, length(uv + vec2(0.0, k))));
	}
	float centre = 1.0 - smoothstep(0.004, 0.007, d);
	float vignette = smoothstep(r - 0.3, r, d) * 0.55;
	float a = max(outside, max(max(lines, dots) * (1.0 - outside), vignette));
	vec3 col = vec3(0.0);
	if (centre > 0.0) { col = mix(col, vec3(1.0, 0.12, 0.1), centre); a = max(a, centre); }
	COLOR = vec4(col, a);
}
"""

const BLIND_TIPS := [
	"Watch for objects that don't match the room.",
	"Shooting a fake prop hurts you - look before you fire.",
	"Q scans for nearby real props, twice per round.",
	"A moving prop tilts slightly - catch it on the move.",
	"R reloads the AK. G throws your one grenade.",
	"The last prop gets a sniper rifle - keep your distance.",
	"Check corners, behind furniture and under desks.",
]

var _blind: ColorRect
var _blind_label: Label
var _blind_count: Label
var _blind_tip: Label
var _feed: VBoxContainer
var _hitmarker: Label
var _damage: ColorRect
var _notice: Label
var _recap: Label
var _vote: Label
var _chat_box: VBoxContainer
var _chat_edit: LineEdit
var _chat_lines: Array = [] # [Label, expire_msec]
var chat_open := false
var _sniper_marker: Label # red warning for hunters after a sniper shot
var _sniper_pos := Vector3.ZERO
var _sniper_until_ms := 0
var _timer_phase := -1 # round timer warning state
var _timer_prev_sec := -1
var _timer_final := false
var _battery_box: ColorRect # night hunter flashlight charge (background)
var _battery_fill: ColorRect
var _battery_label: Label


func _ready() -> void:
	_blind = ColorRect.new()
	_blind.color = Color(0, 0, 0, 1)
	_blind.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_blind)
	_blind.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_blind_label = _label(30, HORIZONTAL_ALIGNMENT_CENTER)
	_blind.add_child(_blind_label)
	_blind_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_blind_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_blind_label.offset_top = -220
	_blind_count = _label(96, HORIZONTAL_ALIGNMENT_CENTER)
	_blind.add_child(_blind_count)
	_blind_count.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_blind_count.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_blind_count.offset_top = -60
	_blind_tip = _label(20, HORIZONTAL_ALIGNMENT_CENTER)
	_blind_tip.modulate = Color(1, 1, 1, 0.75)
	_blind.add_child(_blind_tip)
	_blind_tip.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_blind_tip.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_blind_tip.offset_top = 130

	_damage = ColorRect.new()
	_damage.color = Color(0.9, 0.05, 0.05, 0.0)
	_damage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_damage)
	_damage.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	_hitmarker = _label(44, HORIZONTAL_ALIGNMENT_CENTER)
	_hitmarker.text = "X"
	_hitmarker.modulate = Color(1, 1, 1, 0)
	add_child(_hitmarker)
	_hitmarker.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_hitmarker.vertical_alignment = VERTICAL_ALIGNMENT_CENTER

	_notice = _label(24, HORIZONTAL_ALIGNMENT_CENTER)
	_notice.modulate = Color(1, 0.9, 0.5, 0)
	add_child(_notice)
	_notice.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_notice.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_notice.offset_top = 140

	_scope = ColorRect.new()
	var sm := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = SCOPE_SHADER
	sm.shader = sh
	_scope.material = sm
	_scope.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_scope.visible = false
	add_child(_scope)
	_scope.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_cross = _label(PH.CROSSHAIR_BASE_SIZE, HORIZONTAL_ALIGNMENT_CENTER)
	_cross.text = "+"
	add_child(_cross)
	_cross.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_cross.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_apply_crosshair()
	_fps = _label(16, HORIZONTAL_ALIGNMENT_RIGHT)
	add_child(_fps)
	_fps.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_fps.position = Vector2(-110, 4)
	_fps.size = Vector2(100, 24)
	_fps.modulate = Color(0.75, 1.0, 0.75, 0.85)

	_center = _label(40, HORIZONTAL_ALIGNMENT_CENTER)
	add_child(_center)
	_center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_center.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_center.offset_top = -200 # sit above the crosshair

	# Small hint under the lobby's start prompt, for a player's first two rounds.
	_new_hint = _label(20, HORIZONTAL_ALIGNMENT_CENTER)
	_new_hint.text = "New here?  Press Esc > How to play"
	_new_hint.modulate = Color(0.72, 0.9, 1.0, 0.92)
	_new_hint.visible = false
	add_child(_new_hint)
	_new_hint.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_new_hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_new_hint.offset_top = -80

	_build_scoreboard()

	_death_label = _label(46, HORIZONTAL_ALIGNMENT_CENTER)
	_death_label.modulate = Color(1.0, 0.4, 0.35)
	_death_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_death_label.visible = false
	add_child(_death_label)
	_death_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_death_label.offset_top = -120

	_intro = _label(44, HORIZONTAL_ALIGNMENT_CENTER)
	_intro.modulate = Color(1.0, 0.86, 0.5)
	_intro.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_intro.visible = false
	add_child(_intro)
	_intro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_intro.offset_top = -60

	_recap = _label(24, HORIZONTAL_ALIGNMENT_CENTER)
	_recap.modulate = Color(1, 1, 1, 0.92)
	add_child(_recap)
	_recap.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_recap.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_recap.offset_top = 40

	_vote = _label(18, HORIZONTAL_ALIGNMENT_CENTER)
	_vote.modulate = Color(1.0, 0.9, 0.5)
	_vote.visible = false
	add_child(_vote)
	_vote.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_vote.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_vote.offset_top = 295

	# End-of-round award cards (server decides, HUD shows them during ROUND_OVER).
	_awards_root = VBoxContainer.new()
	_awards_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_awards_root.visible = false
	add_child(_awards_root)
	_awards_root.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_awards_root.offset_left = 24
	_awards_root.offset_right = -24
	_awards_root.offset_top = 96
	_awards_root.offset_bottom = 240
	var awards_title := _label(17, HORIZONTAL_ALIGNMENT_LEFT)
	awards_title.text = "ROUND AWARDS"
	awards_title.label_settings.font_color = Color(1.0, 0.85, 0.45)
	awards_title.modulate.a = 0.9
	_awards_root.add_child(awards_title)
	_awards_cards = HBoxContainer.new()
	_awards_cards.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_awards_cards.alignment = BoxContainer.ALIGNMENT_BEGIN
	_awards_cards.add_theme_constant_override("separation", 10)
	_awards_root.add_child(_awards_cards)

	_chat_box = VBoxContainer.new()
	_chat_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_chat_box.alignment = BoxContainer.ALIGNMENT_END
	add_child(_chat_box)
	_chat_box.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	_chat_box.offset_left = 24
	_chat_box.offset_right = 560
	_chat_box.offset_top = -360
	_chat_box.offset_bottom = -130
	_chat_edit = LineEdit.new()
	_chat_edit.placeholder_text = "Say something...  (Enter to send, Esc to cancel)"
	_chat_edit.max_length = PH.CHAT_MAX_LENGTH
	_chat_edit.visible = false
	add_child(_chat_edit)
	_chat_edit.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	_chat_edit.offset_left = 24
	_chat_edit.offset_right = 560
	_chat_edit.offset_top = -124
	_chat_edit.offset_bottom = -90
	_chat_edit.text_submitted.connect(_on_chat_submitted)
	_chat_edit.gui_input.connect(func(ev: InputEvent) -> void:
		if ev.is_action_pressed("ui_cancel"):
			_close_chat()
			_chat_edit.accept_event())

	_top = _label(30, HORIZONTAL_ALIGNMENT_CENTER)
	add_child(_top)
	_top.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_top.offset_top = 14

	_sub = _label(18, HORIZONTAL_ALIGNMENT_CENTER)
	_sub.modulate = Color(1, 1, 1, 0.85)
	add_child(_sub)
	_sub.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_sub.offset_top = 56

	# Host's message of the day, under the lobby title.
	_motd = _label(22, HORIZONTAL_ALIGNMENT_CENTER)
	_motd.modulate = Color(1.0, 0.87, 0.5)
	_motd.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_motd.visible = false
	add_child(_motd)
	_motd.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_motd.offset_top = 84
	_motd.offset_left = 220
	_motd.offset_right = -220

	_info = _label(26, HORIZONTAL_ALIGNMENT_LEFT)
	add_child(_info)
	_info.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_info.offset_top = -200
	_info.offset_bottom = -20
	_info.offset_left = 24
	_info.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM

	# Small night-only flashlight charge bar in the bottom-right corner.
	_battery_box = ColorRect.new()
	_battery_box.color = Color(0, 0, 0, 0.45)
	_battery_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_battery_box.visible = false
	add_child(_battery_box)
	_battery_box.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	_battery_box.offset_left = -238
	_battery_box.offset_top = -60
	_battery_box.offset_right = -24
	_battery_box.offset_bottom = -40
	_battery_fill = ColorRect.new()
	_battery_fill.color = Color(1.0, 0.85, 0.3)
	_battery_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_battery_box.add_child(_battery_fill)
	_battery_fill.position = Vector2(3, 3)
	_battery_fill.size = Vector2(208, 14)
	_battery_label = _label(16, HORIZONTAL_ALIGNMENT_RIGHT)
	_battery_label.visible = false
	add_child(_battery_label)
	_battery_label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	_battery_label.offset_left = -238
	_battery_label.offset_top = -82
	_battery_label.offset_right = -24
	_battery_label.offset_bottom = -62

	_roster = _label(20, HORIZONTAL_ALIGNMENT_LEFT)
	add_child(_roster)
	_roster.position = Vector2(24, 24)

	_sniper_marker = _label(26, HORIZONTAL_ALIGNMENT_CENTER)
	_sniper_marker.modulate = Color(1.0, 0.12, 0.08, 0.0)
	_sniper_marker.size = Vector2(220, 76)
	_sniper_marker.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_sniper_marker.visible = false
	add_child(_sniper_marker)

	_feed = VBoxContainer.new()
	_feed.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_feed)
	_feed.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_feed.offset_left = -520
	_feed.offset_right = -20
	_feed.offset_top = 20


	if Net.args.has("hide-hud"): # screenshot/debug hook
		visible = false


## Tab scoreboard: a clean table that fits 2 or 12 players (team bars, stats, host/you tags).
func _build_scoreboard() -> void:
	_board_root = CenterContainer.new()
	_board_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_board_root.visible = false
	add_child(_board_root)
	_board_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.custom_minimum_size = Vector2(840, 0)
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.045, 0.05, 0.075, 0.93)
	st.set_corner_radius_all(12)
	st.set_content_margin_all(16)
	st.set_border_width_all(1)
	st.border_color = Color(0.95, 0.8, 0.4, 0.35)
	panel.add_theme_stylebox_override("panel", st)
	_board_root.add_child(panel)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	panel.add_child(box)

	var top := HBoxContainer.new()
	box.add_child(top)
	var title := _plain_label("SCOREBOARD", 24, Color(1.0, 0.85, 0.45))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(title)
	var hint := _plain_label("hold Tab", 14, Color(1, 1, 1, 0.55), HORIZONTAL_ALIGNMENT_RIGHT)
	hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(hint)

	var sep := ColorRect.new()
	sep.color = Color(1.0, 0.8, 0.4, 0.3)
	sep.custom_minimum_size = Vector2(0, 2)
	sep.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(sep)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 8)
	box.add_child(header)
	_board_cell(header, 6, "", HORIZONTAL_ALIGNMENT_LEFT, Color(1, 1, 1), 13)
	_board_cell(header, 24, "", HORIZONTAL_ALIGNMENT_CENTER, Color(1, 1, 1), 13)
	_board_cell(header, 240, "PLAYER", HORIZONTAL_ALIGNMENT_LEFT, Color(1, 1, 1, 0.55), 13, true)
	_board_cell(header, 90, "TEAM", HORIZONTAL_ALIGNMENT_LEFT, Color(1, 1, 1, 0.55), 13)
	_board_cell(header, 64, "SCORE", HORIZONTAL_ALIGNMENT_RIGHT, Color(1, 1, 1, 0.55), 13)
	_board_cell(header, 64, "FINDS", HORIZONTAL_ALIGNMENT_RIGHT, Color(1, 1, 1, 0.55), 13)
	_board_cell(header, 64, "DEATHS", HORIZONTAL_ALIGNMENT_RIGHT, Color(1, 1, 1, 0.55), 13)
	_board_cell(header, 64, "TAUNTS", HORIZONTAL_ALIGNMENT_RIGHT, Color(1, 1, 1, 0.55), 13)
	_board_cell(header, 72, "PING", HORIZONTAL_ALIGNMENT_RIGHT, Color(1, 1, 1, 0.55), 13)

	_board_rows = VBoxContainer.new()
	_board_rows.add_theme_constant_override("separation", 3)
	box.add_child(_board_rows)


## A plain (non-outlined-to-death) label for the scoreboard and award cards.
func _plain_label(text: String, size: int, color: Color, align := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := Label.new()
	var ls := LabelSettings.new()
	ls.font_size = size
	ls.font_color = color
	ls.outline_size = 4
	ls.outline_color = Color(0, 0, 0, 0.8)
	l.label_settings = ls
	l.text = text
	l.horizontal_alignment = align
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _board_cell(parent: HBoxContainer, width: float, text: String, align: HorizontalAlignment,
		color: Color, font_size: int, expand := false) -> Label:
	var l := _plain_label(text, font_size, color, align)
	l.custom_minimum_size.x = width
	if expand:
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(l)
	return l


## A tiny coloured tag ("HOST", "YOU") inside the player cell.
func _board_chip(text: String, color: Color) -> Label:
	var chip := Label.new()
	var st := StyleBoxFlat.new()
	st.bg_color = color.darkened(0.62)
	st.set_corner_radius_all(3)
	st.content_margin_left = 4
	st.content_margin_right = 4
	st.content_margin_top = 0
	st.content_margin_bottom = 0
	chip.add_theme_stylebox_override("normal", st)
	chip.add_theme_color_override("font_color", color)
	chip.add_theme_font_size_override("font_size", 11)
	chip.text = text
	chip.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return chip


func _create_board_row(id: int) -> void:
	var row := PanelContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var st := StyleBoxFlat.new()
	st.bg_color = Color(1, 1, 1, 0.04)
	st.set_corner_radius_all(5)
	st.content_margin_left = 0
	st.content_margin_right = 0
	st.content_margin_top = 5
	st.content_margin_bottom = 5
	st.set_border_width_all(1)
	st.border_color = Color(0, 0, 0, 0)
	row.add_theme_stylebox_override("panel", st)
	_board_rows.add_child(row)

	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	row.add_child(h)
	var bar := ColorRect.new()
	bar.custom_minimum_size = Vector2(6, 24)
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(bar)
	var alive := _board_cell(h, 24, "", HORIZONTAL_ALIGNMENT_CENTER, Color(1, 1, 1), 18)
	var name_box := HBoxContainer.new()
	name_box.custom_minimum_size.x = 240
	name_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_box.add_theme_constant_override("separation", 6)
	h.add_child(name_box)
	var name := _plain_label("", 18, Color(1, 1, 1))
	name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name.clip_text = true
	name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	name_box.add_child(name)
	var host := _board_chip("HOST", Color(1.0, 0.8, 0.35))
	host.visible = false
	name_box.add_child(host)
	var you := _board_chip("YOU", Color(0.55, 0.85, 1.0))
	you.visible = false
	name_box.add_child(you)
	var team := _board_cell(h, 90, "", HORIZONTAL_ALIGNMENT_LEFT, Color(1, 1, 1), 14)
	var score := _board_cell(h, 64, "0", HORIZONTAL_ALIGNMENT_RIGHT, Color(1, 1, 1), 18)
	var finds := _board_cell(h, 64, "0", HORIZONTAL_ALIGNMENT_RIGHT, Color(1, 1, 1), 18)
	var deaths := _board_cell(h, 64, "0", HORIZONTAL_ALIGNMENT_RIGHT, Color(1, 1, 1), 18)
	var taunts := _board_cell(h, 64, "0", HORIZONTAL_ALIGNMENT_RIGHT, Color(1, 1, 1), 18)
	var ping := _board_cell(h, 72, "-", HORIZONTAL_ALIGNMENT_RIGHT, Color(1, 1, 1, 0.7), 15)

	_board_row_nodes[id] = row
	_board_row_labels[id] = {"bar": bar, "alive": alive, "name": name, "host": host, "you": you,
		"team": team, "score": score, "finds": finds, "deaths": deaths, "taunts": taunts,
		"ping": ping, "style": st}


## Rebuild rows only when needed and refresh the values ~4x/s while the board is open.
func _refresh_scoreboard() -> void:
	var players: Array = game.all_players()
	players.sort_custom(func(a: Node, b: Node) -> bool:
		if a.score != b.score:
			return a.score > b.score
		if a.finds != b.finds:
			return a.finds > b.finds
		return str(a.display_name).nocasecmp_to(str(b.display_name)) < 0)
	var me: Node = game.local_player()
	var seen := {}
	for i in players.size():
		var p: Node = players[i]
		seen[p.peer_id] = true
		if not _board_row_nodes.has(p.peer_id):
			_create_board_row(p.peer_id)
		var row: PanelContainer = _board_row_nodes[p.peer_id]
		_board_rows.move_child(row, i)
		_update_board_row(p, i, me)
	for id in _board_row_nodes.keys():
		if not seen.has(id):
			var row: PanelContainer = _board_row_nodes[id]
			_board_rows.remove_child(row)
			row.queue_free()
			_board_row_nodes.erase(id)
			_board_row_labels.erase(id)


func _update_board_row(p: Node, index: int, me: Node) -> void:
	var labels: Dictionary = _board_row_labels[p.peer_id]
	var row: PanelContainer = _board_row_nodes[p.peer_id]
	var is_me: bool = p == me
	var playing: bool = p.team != PH.Team.NONE
	var team_color := Color(1.0, 0.45, 0.32) if p.team == PH.Team.HUNTER else Color(0.4, 0.85, 0.55)
	if not playing:
		team_color = Color(0.6, 0.62, 0.68)
	var bar: ColorRect = labels["bar"]
	bar.color = team_color
	var alive: Label = labels["alive"]
	var name: Label = labels["name"]
	name.text = str(p.display_name)
	name.label_settings.font_color = Color(1.0, 0.85, 0.45) if is_me else Color(1, 1, 1)
	var host: Label = labels["host"]
	host.visible = p.peer_id == 1
	var you: Label = labels["you"]
	you.visible = is_me
	var team: Label = labels["team"]
	team.text = PH.team_name(p.team).to_upper() if playing else "SPECTATOR"
	team.label_settings.font_color = team_color
	if playing and p.alive:
		alive.text = "●"
		alive.label_settings.font_color = Color(0.45, 1.0, 0.55)
	elif playing:
		alive.text = "✕"
		alive.label_settings.font_color = Color(1.0, 0.38, 0.32)
	else:
		alive.text = "–"
		alive.label_settings.font_color = Color(1, 1, 1, 0.35)
	var score: Label = labels["score"]
	score.text = str(p.score)
	var finds: Label = labels["finds"]
	finds.text = str(p.finds)
	var deaths: Label = labels["deaths"]
	deaths.text = str(p.deaths)
	var taunts: Label = labels["taunts"]
	taunts.text = str(p.taunts)
	var ping: Label = labels["ping"]
	ping.text = _ping_text(p.peer_id)
	var st: StyleBoxFlat = labels["style"]
	if is_me:
		st.bg_color = Color(1.0, 0.8, 0.35, 0.16)
		st.border_color = Color(1.0, 0.8, 0.35, 0.55)
	else:
		st.bg_color = Color(1, 1, 1, 0.045 if index % 2 == 0 else 0.015)
		st.border_color = Color(0, 0, 0, 0)
	row.modulate = Color(1, 1, 1, 1.0 if (not playing or p.alive) else 0.6)


## Server award list -> cards. Empty list hides the row.
func set_awards(items: Array) -> void:
	_awards = items
	for c in _awards_cards.get_children():
		_awards_cards.remove_child(c)
		c.queue_free()
	for a in items:
		_awards_cards.add_child(_make_award_card(a as Dictionary))


func _make_award_card(a: Dictionary) -> PanelContainer:
	var kind := str(a.get("award", ""))
	var color := _award_color(kind)
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.custom_minimum_size = Vector2(170, 76)
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.05, 0.06, 0.09, 0.92)
	st.set_corner_radius_all(8)
	st.set_content_margin_all(8)
	st.border_width_top = 3
	st.border_color = color
	panel.add_theme_stylebox_override("panel", st)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 0)
	panel.add_child(box)
	box.add_child(_plain_label(str(a.get("title", "")).to_upper(), 11, color))
	var name := _plain_label(str(a.get("name", "")), 18, Color(1, 1, 1))
	name.clip_text = true
	name.custom_minimum_size.x = 154
	box.add_child(name)
	var detail := _plain_label(str(a.get("detail", "")), 12, Color(1, 1, 1, 0.65))
	detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(detail)
	return panel


func _award_color(kind: String) -> Color:
	match kind:
		"best_hider":
			return Color(0.45, 0.9, 0.55)
		"sharpshooter":
			return Color(1.0, 0.65, 0.3)
		"loudmouth":
			return Color(0.75, 0.6, 1.0)
		"decoy_master":
			return Color(0.4, 0.75, 1.0)
	return Color(1.0, 0.85, 0.45)


func _label(font_size: int, align: HorizontalAlignment) -> Label:
	var l := Label.new()
	var ls := LabelSettings.new()
	ls.font_size = font_size
	ls.outline_size = 8
	ls.outline_color = Color(0, 0, 0, 0.85)
	l.label_settings = ls
	l.horizontal_alignment = align
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


## Apply the Esc menu crosshair preset; only restyles when the colour or size changed.
func _apply_crosshair() -> void:
	var color_name := Settings.crosshair_color
	var size := clampf(Settings.crosshair_size, PH.CROSSHAIR_SIZE_MIN, PH.CROSSHAIR_SIZE_MAX)
	if color_name == _cross_color and is_equal_approx(size, _cross_size):
		return
	_cross_color = color_name
	_cross_size = size
	_cross.label_settings.font_color = Settings.crosshair_rgb()
	_cross.label_settings.font_size = maxi(roundi(PH.CROSSHAIR_BASE_SIZE * size), 8)
	_cross.label_settings.outline_size = maxi(roundi(8.0 * size), 2)
	print("[PH] crosshair: %s %.2fx" % [color_name, size])


func add_feed(text: String, kind := "info") -> void:
	var l := RichTextLabel.new()
	l.bbcode_enabled = true
	l.fit_content = true
	l.scroll_active = false
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("normal_font_size", 20)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	l.add_theme_constant_override("outline_size", 6)
	var color := Color(1, 1, 1)
	match kind: # finds are yellow, sniper kills red, everything else stays white
		"find":
			color = Color(1.0, 0.85, 0.3)
		"snipe":
			color = Color(1.0, 0.5, 0.42)
	l.add_theme_color_override("default_color", color)
	var chip := ""
	if text.begins_with("["):
		var close := text.find("]")
		if close > 1:
			var tag := text.substr(1, close - 1)
			var chip_color := _feed_tag_color(tag)
			if chip_color.a > 0.0:
				chip = "[bgcolor=#%s] [color=#ffffff][b]%s[/b][/color] [/bgcolor] " % [
					chip_color.to_html(false), tag.to_upper()]
				text = text.substr(close + 1).strip_edges()
	l.text = "[right]%s%s[/right]" % [chip, text]
	_feed.add_child(l)
	while _feed.get_child_count() > 6:
		var old := _feed.get_child(0)
		_feed.remove_child(old)
		old.queue_free()
	var tw := l.create_tween()
	tw.tween_interval(6.0)
	tw.tween_property(l, "modulate:a", 0.0, 1.0)
	tw.tween_callback(l.queue_free)


## Kill-feed weapon tag colours (empty = leave the text as-is).
func _feed_tag_color(tag: String) -> Color:
	match tag.to_lower():
		"ak":
			return Color(0.78, 0.4, 0.15)
		"shotgun":
			return Color(0.22, 0.45, 0.75)
		"sniper":
			return Color(0.72, 0.14, 0.12)
		"grenade":
			return Color(0.25, 0.55, 0.28)
		"fake":
			return Color(0.36, 0.36, 0.42)
	return Color(0, 0, 0, 0)


## Short-lived personal feedback: "hitmarker", "kill" or "hurt".
func flash(kind: String) -> void:
	match kind:
		"hitmarker", "kill":
			_hitmarker.modulate = Color(1, 0.3, 0.3, 1) if kind == "kill" else Color(1, 1, 1, 1)
			_hitmarker.scale = Vector2.ONE
			var tw := _hitmarker.create_tween()
			tw.tween_property(_hitmarker, "modulate:a", 0.0, 0.35 if kind == "hitmarker" else 0.8)
		"laststand", "laststand_you":
			var me: Node = game.local_player()
			if kind == "laststand_you":
				notice("LAST STAND! You have a sniper rifle - take the hunters out! (Right click: zoom)")
			elif me and me.team == PH.Team.HUNTER:
				notice("LAST STAND! The last prop has a sniper rifle - careful!")
			else:
				notice("LAST STAND! The last prop has a sniper rifle!")
		"hurt":
			_damage.color.a = 0.35
			var tw := _damage.create_tween()
			tw.tween_property(_damage, "color:a", 0.0, 0.4)


## A Last Stand sniper fired: mark where the shot came from for a couple of seconds.
func show_sniper_reveal(pos: Vector3) -> void:
	var me: Node = game.local_player()
	if me == null or me.team != PH.Team.HUNTER:
		return
	_sniper_pos = pos
	_sniper_until_ms = Time.get_ticks_msec() + int(PH.SNIPER_REVEAL_TIME * 1000.0)
	_sniper_marker.modulate.a = 1.0
	_sniper_marker.visible = true
	print("[PH] %s: sniper revealed by the shot" % Net.local_name)


func _update_sniper_marker(me: Node) -> void:
	if Time.get_ticks_msec() >= _sniper_until_ms or me.team != PH.Team.HUNTER:
		_sniper_marker.visible = false
		return
	var vp := get_viewport().get_visible_rect().size
	var aim: Vector3 = _sniper_pos + Vector3.UP * 1.2
	var p: Vector2 = me.camera.unproject_position(aim)
	if me.camera.is_position_behind(aim):
		p = vp - p # mirror to the correct edge when the sniper is behind us
	p.x = clampf(p.x, 70.0, vp.x - 70.0)
	p.y = clampf(p.y, 50.0, vp.y - 50.0)
	_sniper_marker.position = p - Vector2(110, 38)
	_sniper_marker.text = "SNIPER!\n%d m" % roundi(me.global_position.distance_to(_sniper_pos))
	var left := (_sniper_until_ms - Time.get_ticks_msec()) / 1000.0
	_sniper_marker.modulate.a = clampf(left / 0.4, 0.0, 1.0)
	_sniper_marker.visible = true


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_hud"):
		visible = not visible
		print("[PH] %s: HUD %s" % [Net.local_name, "shown" if visible else "hidden"])
		get_viewport().set_input_as_handled()
		return
	if not chat_open and event.is_action_pressed("chat") and game.local_player() != null:
		chat_open = true
		_chat_edit.text = ""
		_chat_edit.visible = true
		_chat_edit.grab_focus()
		get_viewport().set_input_as_handled()


func _on_chat_submitted(text: String) -> void:
	game.send_chat(text)
	_close_chat()


func _close_chat() -> void:
	chat_open = false
	_chat_edit.release_focus()
	_chat_edit.visible = false


func add_chat(from: String, text: String) -> void:
	var l := _label(20, HORIZONTAL_ALIGNMENT_LEFT)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.text = "%s: %s" % [from, text]
	l.label_settings.font_color = Color(0.65, 0.65, 0.68) if from.begins_with("[DEAD]") else Color(0.85, 0.95, 1.0)
	_chat_box.add_child(l)
	_chat_lines.append([l, Time.get_ticks_msec() + 10000])
	while _chat_lines.size() > 8:
		_chat_lines.pop_front()[0].queue_free()


func notice(text: String) -> void:
	_notice.text = text
	_notice.modulate.a = 1.0
	var tw := _notice.create_tween()
	tw.tween_interval(2.0)
	tw.tween_property(_notice, "modulate:a", 0.0, 0.6)


func _process(_delta: float) -> void:
	_apply_crosshair()
	_fps.visible = Settings.show_fps
	if _fps.visible:
		_fps.text = "%d FPS" % Engine.get_frames_per_second()
	# Chat lines fade after a while unless the chat is open.
	var now := Time.get_ticks_msec()
	for entry in _chat_lines:
		entry[0].modulate.a = 1.0 if chat_open else clampf((entry[1] - now) / 1000.0, 0.0, 1.0)
	var me: Node = game.local_player()
	if me == null:
		_top.text = ""
		_sub.text = ""
		_motd.visible = false
		_new_hint.visible = false
		_info.text = ""
		_roster.text = ""
		_cross.visible = false
		_scope.visible = false
		_blind.visible = false
		_sniper_marker.visible = false
		_vote.visible = false
		_board_root.visible = false
		_awards_root.visible = false
		_battery_box.visible = false
		_battery_label.visible = false
		_center.text = "Connecting..."
		return

	var phase: int = game.phase
	var t := ceili(maxf(game.time_left, 0.0))
	var clock := "%d:%02d" % [floori(t / 60.0), t % 60]

	# Count the rounds this peer has played in, for the new-player hint.
	if phase == PH.Phase.HIDING and game.round_num != _last_seen_round:
		_last_seen_round = game.round_num
		_rounds_seen += 1
		if _rounds_seen == 2:
			print("[PH] %s: new-player hint over (2 rounds seen)" % Net.local_name)

	var motd := str(game.motd).strip_edges()
	_motd.visible = phase == PH.Phase.LOBBY and not motd.is_empty()
	if _motd.visible:
		_motd.text = "MOTD: %s" % motd

	if phase == PH.Phase.LOBBY:
		var tags := ""
		if game.night:
			tags += "  -  NIGHT"
		if game.weather != PH.WEATHER_OFF:
			tags += "  -  " + PH.weather_name(game.weather).to_upper()
		_top.text = "LOBBY  -  %s%s  -  %d player(s)" % [MapBuilder.map_name(game.map_id), tags, Net.players.size()]
		var lines := PackedStringArray(["Players:"])
		for id in Net.players:
			lines.append("  " + Net.player_name(id) + (" (host)" if id == 1 else ""))
		lines.append("")
		lines.append("Hide %ds  -  Hunt %d:%02d  -  1 hunter per %d" % [
			roundi(game.hide_time), floori(game.hunt_time / 60.0), roundi(game.hunt_time) % 60, game.players_per_hunter])
		if multiplayer.is_server():
			lines.append("(change map and times in the Esc menu)")
		_roster.text = "\n".join(lines)
	elif phase == PH.Phase.MATCH_OVER:
		_top.text = "MATCH OVER  -  next match in %s" % clock
		_roster.text = ""
	else:
		_top.text = "Round %d  -  %s  -  %s" % [game.round_num, PH.phase_name(phase), clock]
		_roster.text = ""

	_recap.text = ""
	var show_board := (Input.is_action_pressed("scoreboard") or Net.args.has("hold-scoreboard")) and not chat_open
	var board_was_visible := _board_root.visible
	_board_root.visible = show_board
	if show_board:
		if not board_was_visible or now - _board_refresh_ms >= 250:
			_board_refresh_ms = now
			_refresh_scoreboard()
		_center.text = ""
	elif phase == PH.Phase.ROUND_OVER:
		var parts: PackedStringArray = str(game.status_text).split("\n", true, 1)
		_center.text = parts[0]
		_recap.text = parts[1] if parts.size() > 1 else ""
	elif phase == PH.Phase.MATCH_OVER:
		_center.text = "" # the top line already says MATCH OVER; keep the summary uncluttered
		_recap.text = str(game.status_text)
	elif phase == PH.Phase.LOBBY:
		var can_start: bool = multiplayer.is_server() or game.dedicated
		_center.text = "Press ENTER to start the round" if can_start else "Waiting for the host to start..."
	else:
		_center.text = ""
	if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and DisplayServer.get_name() != "headless":
		_center.text += "\n\n(click to play  -  F10 to leave)"
	_new_hint.visible = phase == PH.Phase.LOBBY and _rounds_seen < 2 and not show_board
	if _new_hint.visible and not _hint_logged:
		_hint_logged = true # first two rounds: point new players at the rules
		print("[PH] %s: new-player hint shown" % Net.local_name)

	if phase == PH.Phase.HIDING and me.team == PH.Team.PROP and _intro_phase != phase:
		_intro_phase = phase
		_intro_left = 2.5
		_intro.text = "YOU ARE A PROP\nPress E on an object to disguise"
		print("[PH] %s: intro (prop)" % Net.local_name)
	elif phase != PH.Phase.HIDING:
		_intro_phase = -1
	if _intro_left > 0.0:
		_intro_left = maxf(_intro_left - _delta, 0.0)
		_intro.visible = true
		_intro.modulate.a = clampf(_intro_left / 0.5, 0.0, 1.0)
		if _intro_left <= 0.0:
			_intro.visible = false
	_vote.visible = phase == PH.Phase.ROUND_OVER and game.time_left <= 5.0 and MapBuilder.count() > 1 \
		and not show_board and not me.kill_cam_active()
	if _vote.visible:
		var vote_lines := PackedStringArray(["NEXT MAP  -  press 1-%d to vote" % mini(6, MapBuilder.count())])
		for i in mini(6, MapBuilder.count()):
			var n := int(game.vote_counts.get(i, 0))
			var line := "[%d] %s: %d - %s" % [i + 1, MapBuilder.map_name(i), n, MapBuilder.desc(i)]
			if me.my_vote == i:
				line += "  <- your vote"
			vote_lines.append(line)
		_vote.text = "\n".join(vote_lines)
		_recap.text = "" # the vote replaces the recap for the last 5 s
	# Server award cards: shown during ROUND_OVER (next to the recap/vote), cleared in the lobby.
	_awards_root.visible = phase == PH.Phase.ROUND_OVER and not _awards.is_empty() and not show_board
	if phase == PH.Phase.LOBBY and not _awards.is_empty():
		_awards.clear()
		for c in _awards_cards.get_children():
			_awards_cards.remove_child(c)
			c.queue_free()
	_timer_warnings(phase, t, game.time_left)
	_top.label_settings.font_color = Color(1.0, 0.28, 0.22) \
		if phase == PH.Phase.HUNTING and game.time_left <= 10.0 and game.time_left > 0.0 else Color(1, 1, 1)
	_sub.text = _help(me, phase)
	_info.text = _status(me, phase)
	var show_battery: bool = game.night and me.team == PH.Team.HUNTER and me.alive \
		and (phase == PH.Phase.HIDING or phase == PH.Phase.HUNTING)
	_battery_box.visible = show_battery
	_battery_label.visible = show_battery
	if show_battery:
		var charge := clampf(me.battery, 0.0, 1.0)
		_battery_fill.size = Vector2((_battery_box.size.x - 6.0) * charge, 14.0)
		_battery_fill.color = Color(1.0, 0.32, 0.24) if charge <= 0.25 else Color(1.0, 0.85, 0.3)
		_battery_label.text = "FLASHLIGHT %s  %d%%" % ["ON" if me.flashlight_on else "OFF",
			roundi(charge * 100.0)]
	_blind.visible = me.team == PH.Team.HUNTER and phase == PH.Phase.HIDING
	_scope.visible = me.alive and me.armed and me.zoomed and me.camera.fov < PH.SNIPER_ZOOM_FOV + 12.0
	_cross.visible = me.alive and (me.team == PH.Team.HUNTER or me.armed) and not _blind.visible and not _scope.visible
	_update_sniper_marker(me)
	var dying: bool = me.kill_cam_active() and (phase == PH.Phase.HIDING or phase == PH.Phase.HUNTING)
	_death_label.visible = dying or Net.args.has("hold-death")
	if dying:
		_death_label.text = "FOUND BY %s\nwith the %s" % [me.kill_cam_killer_name(), me.kill_cam_weapon()]
		_center.text = ""
		_recap.text = ""
	elif Net.args.has("hold-death"): # screenshot hook
		_death_label.text = "FOUND BY Hunter\nwith the AK-47"
	else:
		_death_label.text = ""
	if _blind.visible:
		_blind_label.text = "HUNTERS - GET READY"
		_blind_count.text = "%d" % t
		var tip_i := posmod(game.round_num * 3 + int(game.time_left / 4.0), BLIND_TIPS.size())
		_blind_tip.text = BLIND_TIPS[tip_i]


## Beeps at 1:00 and 0:30 left, then every second for the last 10 s. The clock turns red too.
func _timer_warnings(phase: int, sec: int, time_left: float) -> void:
	if phase != _timer_phase: # new phase: start the warning state fresh
		_timer_phase = phase
		_timer_prev_sec = -1
		_timer_final = false
	if phase != PH.Phase.HUNTING or time_left <= 0.0:
		return
	if _timer_prev_sec < 0: # first frame of the hunt: no threshold crossed yet
		_timer_prev_sec = sec
		return
	if _timer_prev_sec > 60 and sec <= 60:
		Sfx.play_ui(self, "timer", -5.0)
		print("[PH] %s: round timer at 60 s" % Net.local_name)
	if _timer_prev_sec > 30 and sec <= 30:
		Sfx.play_ui(self, "timer", -5.0)
		print("[PH] %s: round timer at 30 s" % Net.local_name)
	if sec <= 10 and not _timer_final:
		_timer_final = true
		print("[PH] %s: timer warnings - last 10 s" % Net.local_name)
	if sec <= 10 and sec < _timer_prev_sec:
		Sfx.play_ui(self, "tick", -2.0)
	_timer_prev_sec = sec


func _help(me: Node, phase: int) -> String:
	if phase != PH.Phase.ROUND_OVER and phase != PH.Phase.MATCH_OVER and phase != PH.Phase.LOBBY \
			and not me.alive and me.kill_cam_active():
		return "KILL CAM - killed by %s  (%.1fs)" % [me.kill_cam_killer_name(), me.kill_cam_time_left()]
	if phase == PH.Phase.MATCH_OVER:
		return "Match over - MVP and stats above. Scores reset when the summary ends."
	if phase == PH.Phase.LOBBY:
		return "WASD move  -  Space jump  -  Shift sprint  -  Tab scores  -  Y chat  -  Esc menu"
	if phase == PH.Phase.ROUND_OVER:
		return "Back to the lobby in a moment...  -  1-%d: vote for the next map" % mini(6, MapBuilder.count()) \
			if MapBuilder.count() > 1 else "Back to the lobby in a moment..."
	if not me.alive:
		if me.team == PH.Team.NONE:
			return "Spectating - you will join the next round."
		var target: Node = me.spectate_target()
		if target:
			return "Watching %s (%s)  -  Click / Right click: next / previous  -  %s: free camera" % [
				target.display_name, PH.team_name(target.team), Net.key_text("free_cam")]
		return "Free cam - %d m/s  -  WASD/Space/Ctrl: fly  -  Shift: fast (3x)  -  %s: follow cam" % [
			roundi(me.free_cam_speed()), Net.key_text("free_cam")]
	if me.team == PH.Team.HUNTER:
		return "Left click: shoot  -  1/2: AK/shotgun  -  R: reload  -  Q: scanner  -  G: grenade  -  Ctrl: crouch  -  Fake props hurt you." + (
			"\nNight: L toggles your flashlight - watch the battery." if game.night else "")
	if me.armed:
		return "LAST STAND - Left click: shoot (%d rounds)  -  Right click: zoom  -  Shift: steady aim  -  E: disguise" % PH.SNIPER_AMMO
	if me.team == PH.Team.PROP:
		return "E: disguise  -  F: decoy clone  -  R: lock rotation  -  T: taunt (+%d pt)  -  U: unstuck  -  C: freeze" % PH.SCORE_TAUNT
	return ""


func _status(me: Node, phase: int) -> String:
	if phase == PH.Phase.LOBBY:
		return "%s\nRoom: %s" % [Net.player_name(me.peer_id), me.room_name]
	if not me.alive:
		var mode := "Spectating"
		if me.free_cam or me.spectate_target() == null:
			mode = "Free cam - %d m/s (Shift: fast)" % roundi(me.free_cam_speed())
		return "Room: %s\n%s  -  %s  -  OUT" % [me.room_name, PH.team_name(me.team), mode]
	var s := "Room: %s\n%s  -  Health %d / %d  -  Score %d" % [
		me.room_name, PH.team_name(me.team), me.health, me.max_health, me.score]
	if me.team == PH.Team.HUNTER:
		var weapon_text := "Shotgun" if me.weapon == 1 else "AK-47 %d/%d" % [me.ak_ammo, PH.AK_MAG]
		if me.weapon == 0 and me.reloading:
			weapon_text = "AK-47 reloading..."
		s += "\nWeapon: %s  -  Scanner: %d/%d (Q)  -  Grenade: %s" % [
			weapon_text, me.scanner_uses, PH.SCANNER_USES,
			"ready (G)" if me.grenades_left > 0 else "used"]
		s += "\nStamina: %d%%%s" % [roundi(me.stamina / PH.STAMINA_MAX * 100.0),
			" (recovering)" if me.stamina <= 0.0 else ""]
		if game.night:
			s += "\nFlashlight: %s %d%% (L)" % ["on" if me.flashlight_on else "off",
				roundi(me.battery * 100.0)]
		if me.crouching:
			s += "\nCrouching - smaller and quieter"
	if me.team == PH.Team.PROP:
		s += "\nDisguise: %s%s  -  Clone: %s (F)" % [PropLibrary.prop_name(me.current_form()),
			"  (locked)" if me.rotation_locked else "", "ready" if me.clones_left > 0 else "used"]
		if me.freezing:
			s += "\nFROZEN - cannot move, jump or turn (%s %s)" % [Net.key_text("freeze"), "to unfreeze" if Settings.freeze_toggle else "held"]
		if me.speed_burst_left() > 0.0:
			s += "\nAdrenaline! %.1fs" % me.speed_burst_left()
	if me.armed:
		var rifle := "Rifle %d/%d%s" % [me.ammo, PH.SNIPER_AMMO, "  (empty)" if me.ammo <= 0 else ""]
		s += "\n%s  -  steady aim %.1f s (hold Shift while scoped)" % [rifle, me.steady_time_left()]
	return s


## Ping for one peer: local, the server (from a client) or another client (server only).
func _ping_text(id: int) -> String:
	if id == multiplayer.get_unique_id():
		return "local"
	var mp := multiplayer.multiplayer_peer
	if mp is ENetMultiplayerPeer:
		var ep: ENetPacketPeer = (mp as ENetMultiplayerPeer).get_peer(id)
		if ep:
			return "%dms" % roundi(ep.get_statistic(ENetPacketPeer.PEER_ROUND_TRIP_TIME))
	return "-"
