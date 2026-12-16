extends CanvasLayer
## On-screen UI, rebuilt from game state every frame. Built in code.

var _props_left_logged := -1 # last "props left" count logged (smoke)
var game: Node

var _top: Label
var _sub: Label
var _keys_for := ""
var _keys_t := 0.0
var _motd: Label # host's message of the day in the lobby
var _rounds_seen := 0 # rounds this peer has been in, for the new-player hint (first 2)
var _last_seen_round := -1
var _hint_logged := false
var _center: Label
var _new_hint: Label # "New here?" lobby hint for a player's first two rounds
var _info: Label
var _lobby: LobbyBoard # the lobby: who is here and ready, who hunts next
var _strip: LobbyBoard.Strip # ...and what happens next, which key does what
var _voices: Control
var _ballot: BallotCard
var _board_root: CenterContainer
var _board_rows: VBoxContainer
var _board_row_nodes := {} # peer id -> PanelContainer
var _board_row_labels := {} # peer id -> {bar, alive, name, host, you, team, score, finds, deaths, taunts, ping, style}
var _board_refresh_ms := 0
var _awards_root: VBoxContainer
var _awards_cards: VBoxContainer
var _awards_text := "-" # the recap lines the cards were made from
var _awards: Array = []
var _level_card: LevelCard # experience after a round
var xp_bar: XpBar # experience while one plays (1.31.0)
var buy: BuyHud # Bomb's buy menu (1.31.0)
var _cards: MomentCards # the staged moments: headline, hiding places, found by, Last Stand
var _intro: Label
var _intro_left := 0.0
var _intro_phase := -1
var _banner_phase := -1 # HUNTING start banner ("THE HUNT IS ON" / "HUNTERS RELEASED")
var _cross: Reticle # crosshair and hit marks
var _job_card: JobCard # a prop's side job, on the left: the list of who talks goes under it
var _picks: PickMarks # what a prop player can turn into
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
	"{scanner} scans for nearby real props, twice per round.",
	"A moving prop rolls, hops or waddles - catch it on the move.",
	"{lock_rotation} reloads the AK. {grenade} throws a grenade.",
	"The last prop gets a sniper rifle. See its scope glint? Get behind something.",
	"Check corners, behind furniture and under desks.",
]

var _blind: ColorRect
var _blind_layer: CanvasLayer # own layer under the HUD: F1 (hide HUD) must never lift the blindfold
var _blind_logged_round := -1
var _blind_board: MomentCards.WaitBoard
var _kit_board: KitBoard
var _texts_low := false # messages, chat and the loudspeaker's words lie under the waiting board's tools
var _feed: VBoxContainer
var _dmg_view: Control # red arcs pointing at whoever just shot us
var _dmg_marks: Array = [] # [world direction to the shooter, msec]
var _damage: ColorRect
var _notice: Label
var _notice_phase := 0 # when it was said
var _tips: Control # first-time tips (tips.gd)
var _notice_tween: Tween
var _caption: RichTextLabel # what the voice of the map is saying
var _caption_tween: Tween
var _recap: Label
var _vote: Label
var _chat_box: VBoxContainer
var _chat_edit: LineEdit
var _chat_lines: Array = [] # [Label, expire_msec]
var chat_open := false
var _watching: WatchTag # out: whom you watch, and the keys for it
var _duel: DuelHud # Last Stand: head start, room calls, hunters left
var _fuse: FuseStrip # a quiet prop's own: how long until it is heard
var fight: FightHud # the shooter modes have their own picture
var _fight_board: FightHud.Board
var _care: PanelContainer # a prop in careful mode: what the wheel and the keys do
var _care_text: Label
var _heard: HeardMarks # hunters: which way a taunt out of sight came from
var _timer_phase := -1 # round timer warning state
var _timer_prev_sec := -1
var _timer_final := false
var _top_panel: PanelContainer # round/phase/clock + key help, top centre
var _status_panel: PanelContainer # bottom-left: team, health bar, room and ability lines
var _status_head: Label
var _hp_row: HBoxContainer
var _hp_back: ColorRect
var _hp_fill: ColorRect
var _hp_text: Label
var _ammo_panel: PanelContainer # bottom-right: weapon, ammo, scanner/grenade
var _ammo_big: Label
var _ammo_max: Label
var _ammo_name: Label
var _ammo_extra: Label
var _recap_panel: PanelContainer
var _vote_panel: PanelContainer
var _vote_board: MomentCards.VoteBoard
var _low_hp: ColorRect # red edge vignette at low health
var _penalty: Label # "-3 FAKE" under the crosshair after shooting a fake prop
const LOW_HP_SHADER := """
shader_type canvas_item;
uniform float strength = 0.0;
void fragment() {
	vec2 uv = UV * 2.0 - 1.0;
	float d = length(uv * vec2(0.9, 1.1));
	COLOR = vec4(0.7, 0.0, 0.02, smoothstep(0.6, 1.45, d) * strength);
}
"""
var _shown_last := {} # Control -> visible last frame (slap-in edges)
var _results_root: Control # MATCH_OVER results screen
var _results_card: Control
var _results_body: VBoxContainer
var _results_mvp: Control
var _results := {} # game._match_results_data(); cleared back in the lobby
var _loading: MomentCards.LoadingCard # map-change card
var _loading_tween: Tween
var _loading_shown_ms := 0
var _joining := false # the card says "Joining"
var _join_tip := randi() % BLIND_TIPS.size()
var _infection_round := -1 # the last round that began as an infection round
var _known_round := -1
var _battery_box: ColorRect # night hunter flashlight charge (background)
var _battery_fill: ColorRect
var _battery_label: Label


func _ready() -> void:
	_blind_layer = CanvasLayer.new() # a hidden CanvasLayer does not hide the layers under it
	_blind_layer.name = "Blindfold"
	_blind_layer.layer = layer - 1 # drawn under the HUD (chat and timer stay on top), over the world
	add_child(_blind_layer)
	_blind = ColorRect.new()
	_blind.color = Color(0, 0, 0, 1)
	_blind.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_blind_layer.add_child(_blind)
	_blind.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var box_tex := TextureRect.new() # hunters wait with a cardboard box over their head
	box_tex.texture = UiTheme.cardboard_tile()
	box_tex.stretch_mode = TextureRect.STRETCH_TILE
	box_tex.modulate = Color(0.5, 0.42, 0.34)
	box_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_blind.add_child(box_tex)
	box_tex.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_blind_board = MomentCards.WaitBoard.new()
	_blind.add_child(_blind_board)
	_kit_board = KitBoard.new()
	_blind.add_child(_kit_board)

	_cards = MomentCards.new()
	_cards.game = game
	_cards.moments = game.moments
	_cards.name = "MomentCards"
	add_child(_cards) # first: its grey-out veil must not cover the other panels

	_voices = preload("res://scripts/voice_hud.gd").new()
	_voices.game = game
	_voices.name = "Voices"
	add_child(_voices)
	_level_card = LevelCard.new()
	_level_card.name = "LevelCard"
	add_child(_level_card)
	xp_bar = XpBar.new()
	xp_bar.name = "XpBar"
	xp_bar.game = game
	add_child(xp_bar)
	_level_card.on_level = xp_bar.level_up
	var shop := CanvasLayer.new() # (over everything else of the HUD, under the Esc menu)
	shop.name = "BuyLayer"
	shop.layer = layer + 1
	add_child(shop)
	buy = BuyHud.new()
	buy.name = "BuyHud"
	buy.game = game
	shop.add_child(buy)
	xp_bar.raise(shop)

	_low_hp = ColorRect.new()
	var lm := ShaderMaterial.new()
	var lsh := Shader.new()
	lsh.code = LOW_HP_SHADER
	lm.shader = lsh
	_low_hp.material = lm
	_low_hp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_low_hp.visible = false
	add_child(_low_hp)
	_low_hp.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	_damage = ColorRect.new()
	# Hurt feedback is a red edge vignette scaled by the hit, not a full-screen wash: the old
	# 0.35-alpha flash tinted the whole view red on every fake-prop penalty (polish 1.15.0).
	var dm := ShaderMaterial.new()
	var dsh := Shader.new()
	dsh.code = LOW_HP_SHADER
	dm.shader = dsh
	dm.set_shader_parameter("strength", 0.0)
	_damage.material = dm
	_damage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_damage)
	_damage.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	# Fake-prop penalty: "-3 FAKE" under the crosshair, so a miss reads differently from a hit.
	_penalty = _label(22, HORIZONTAL_ALIGNMENT_CENTER)
	_penalty.modulate = Color(1.0, 0.55, 0.15, 0.0)
	add_child(_penalty)
	_penalty.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_penalty.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_penalty.offset_top = 70


	_notice = _label(24, HORIZONTAL_ALIGNMENT_CENTER)
	_notice.modulate = Color(1, 0.9, 0.5, 0)
	add_child(_notice)
	_notice.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_notice.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_notice.offset_top = 140

	_caption = RichTextLabel.new()
	_caption.bbcode_enabled = true
	_caption.fit_content = true
	_caption.scroll_active = false
	_caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_caption.modulate.a = 0.0
	_caption.add_theme_font_size_override("normal_font_size", 22)
	_caption.add_theme_font_size_override("bold_font_size", 22)
	_caption.add_theme_constant_override("outline_size", 8)
	_caption.add_theme_color_override("default_color", Color(1.0, 0.98, 0.93))
	_caption.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	add_child(_caption)
	_caption.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_caption.offset_left = -330
	_caption.offset_right = 330
	_caption.offset_top = -100
	_caption.offset_bottom = -30 # under the tips
	_caption.grow_vertical = Control.GROW_DIRECTION_BEGIN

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
	_picks = PickMarks.new()
	add_child(_picks)
	_cross = Reticle.new()
	add_child(_cross)
	fight = FightHud.new()
	fight.game = game
	fight.hud = self
	fight.name = "FightHud"
	add_child(fight)
	_fight_board = FightHud.Board.new()
	_fight_board.game = game
	_fight_board.hud = fight
	_fight_board.visible = false
	_watching = WatchTag.new()
	_watching.game = game
	_watching.name = "WatchTag"
	add_child(_watching)
	_duel = DuelHud.new()
	_duel.game = game
	_duel.name = "DuelHud"
	add_child(_duel)
	_heard = HeardMarks.new()
	_heard.game = game
	_heard.name = "HeardMarks"
	add_child(_heard)
	_fuse = FuseStrip.new()
	_fuse.game = game
	_fuse.name = "FuseStrip"
	add_child(_fuse)
	_care = PanelContainer.new()
	_care.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_care.add_theme_stylebox_override("panel", UiTheme.tape_box(18, 3))
	_care_text = Label.new()
	_care_text.add_theme_font_size_override("font_size", 18)
	_care_text.add_theme_color_override("font_color", UiTheme.INK)
	_care_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_care.add_child(_care_text)
	_care.modulate.a = 0.0
	add_child(_care)
	_dmg_view = Control.new()
	_dmg_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_dmg_view)
	_dmg_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_dmg_view.draw.connect(_draw_damage)
	_apply_crosshair()
	_fps = _label(16, HORIZONTAL_ALIGNMENT_RIGHT)
	add_child(_fps)
	_fps.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_fps.position = Vector2(-110, 4)
	_fps.size = Vector2(100, 24)
	_fps.modulate = Color(0.75, 1.0, 0.75, 0.85)

	_center = _label(40, HORIZONTAL_ALIGNMENT_CENTER)
	_center.label_settings = UiTheme.marker_settings(40, UiTheme.PAPER, 10, UiTheme.INK)
	add_child(_center)
	_center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_center.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_center.offset_top = -200 # sit above the crosshair (in the lobby it moves to the bottom: see _process)

	# First-time tips for each team, and the props' taunt wheel (1.17.0).
	_tips = preload("res://scripts/tips.gd").new()
	_tips.name = "Tips"
	_tips.game = game
	add_child(_tips)
	_notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_ballot = BallotCard.new()
	_ballot.name = "BallotCard"
	_ballot.game = game
	add_child(_ballot)
	var slip := JobCard.new()
	_job_card = slip
	slip.name = "JobCard"
	slip.game = game
	add_child(slip)
	var wheel := preload("res://scripts/taunt_wheel.gd").new()
	wheel.name = "TauntWheel"
	wheel.game = game
	add_child(wheel)

	# Small hint under the lobby's start prompt, for a player's first two rounds.
	_new_hint = _label(20, HORIZONTAL_ALIGNMENT_CENTER)
	_new_hint.text = "New here?  Press Esc > How to play"
	_new_hint.modulate = Color(0.72, 0.9, 1.0, 0.92)
	_new_hint.visible = false
	add_child(_new_hint)
	_new_hint.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_new_hint.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_new_hint.offset_bottom = -12

	_build_scoreboard()

	_intro = _label(44, HORIZONTAL_ALIGNMENT_CENTER)
	_intro.label_settings = UiTheme.marker_settings(46, UiTheme.FLUORO, 10, UiTheme.INK)
	_intro.modulate = Color(1, 1, 1) # colour comes from label_settings (gold intro, red/green hunt banner)
	_intro.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_intro.visible = false
	add_child(_intro)
	_intro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_intro.anchor_bottom = 0.5 # above the crosshair, never over it
	_intro.offset_bottom = -110

	_recap_panel = _hud_panel("paper_tape")
	_recap_panel.visible = false
	add_child(_recap_panel)
	_recap_panel.anchor_top = 0.5 # left of the hiding place on screen, opposite the vote
	_recap_panel.anchor_bottom = 0.5
	_recap_panel.offset_left = 24
	_recap_panel.offset_top = -60
	_recap_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	_recap = _ink_label(22, HORIZONTAL_ALIGNMENT_CENTER)
	_recap.label_settings.line_spacing = 4
	_recap_panel.add_child(_recap)

	_vote_panel = _hud_panel("paper_tape")
	_vote_panel.visible = false
	add_child(_vote_panel)
	# Docked at the right edge for the whole ROUND_OVER, beside the recap (it used to replace the
	# recap for the last 5 s only, centred, and the School's long description pushed it off both
	# screen edges - the keys and vote counts were cut off).
	_vote_panel.anchor_left = 1.0
	_vote_panel.anchor_right = 1.0
	_vote_panel.anchor_top = 0.5
	_vote_panel.anchor_bottom = 0.5
	_vote_panel.offset_left = -24
	_vote_panel.offset_right = -24
	_vote_panel.offset_top = -20
	_vote_panel.offset_bottom = -20
	_vote_panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_vote_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	_vote_board = MomentCards.VoteBoard.new()
	_vote_panel.add_child(_vote_board)
	_vote_board.build(_vote_keys(), _k)
	_vote = _label(18, HORIZONTAL_ALIGNMENT_CENTER) # plain-text copy of the vote list; only its visibility is used
	_vote.visible = false
	_vote.modulate.a = 0.0
	add_child(_vote) # in the tree so it is freed with the HUD (an orphan Label leaks at exit)

	# End-of-round award cards (server decides, HUD shows them during ROUND_OVER).
	_awards_root = VBoxContainer.new()
	_awards_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_awards_root.visible = false
	add_child(_awards_root)
	_awards_root.anchor_top = 0.5 # down the left edge, opposite the vote: the middle is for the hiding places
	_awards_root.anchor_bottom = 0.5
	_awards_root.offset_left = 24
	_awards_root.offset_right = 24
	_awards_root.offset_top = -20
	_awards_root.offset_bottom = -20
	_awards_root.grow_vertical = Control.GROW_DIRECTION_BOTH
	_awards_root.grow_horizontal = Control.GROW_DIRECTION_END
	_awards_root.add_theme_constant_override("separation", 10)
	_awards_root.add_child(UiTheme.dymo_label("Round awards", 17, UiTheme.DYMO, Control.SIZE_SHRINK_BEGIN))
	_awards_cards = VBoxContainer.new()
	_awards_cards.mouse_filter = Control.MOUSE_FILTER_IGNORE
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
	_chat_box.grow_vertical = Control.GROW_DIRECTION_BEGIN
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

	_top_panel = PanelContainer.new()
	_top_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top_panel.add_theme_stylebox_override("panel", UiTheme.tape_box(30, 6))
	add_child(_top_panel)
	_top_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_top_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_top_panel.offset_top = 10
	var top_col := VBoxContainer.new()
	top_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_col.add_theme_constant_override("separation", 0)
	_top_panel.add_child(top_col)
	_top = _label(28, HORIZONTAL_ALIGNMENT_CENTER)
	_top.label_settings = UiTheme.marker_settings(27, UiTheme.INK)
	top_col.add_child(_top)
	_sub = _ink_label(17, HORIZONTAL_ALIGNMENT_CENTER, UiTheme.INK_SOFT)
	top_col.add_child(_sub)

	# Host's message of the day, under the lobby title.
	_motd = _label(22, HORIZONTAL_ALIGNMENT_CENTER)
	_motd.label_settings.font_color = UiTheme.FLUORO
	_motd.label_settings.outline_color = UiTheme.INK
	_motd.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_motd.visible = false
	add_child(_motd)
	_motd.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_motd.offset_top = 112
	_motd.offset_left = 220
	_motd.offset_right = -220

	_status_panel = _hud_panel("paper")
	add_child(_status_panel)
	_status_panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	_status_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_status_panel.offset_left = 16
	_status_panel.offset_bottom = -16
	var status_col := VBoxContainer.new()
	status_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	status_col.add_theme_constant_override("separation", 4)
	_status_panel.add_child(status_col)
	_status_head = _label(22, HORIZONTAL_ALIGNMENT_LEFT)
	_status_head.label_settings = UiTheme.marker_settings(23, UiTheme.INK)
	status_col.add_child(_status_head)
	_hp_row = HBoxContainer.new()
	_hp_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hp_row.add_theme_constant_override("separation", 10)
	status_col.add_child(_hp_row)
	var hp_holder := Control.new()
	hp_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hp_holder.custom_minimum_size = Vector2(PH.HUD_HEALTH_BAR_WIDTH, 14)
	hp_holder.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_hp_row.add_child(hp_holder)
	_hp_back = ColorRect.new()
	_hp_back.color = Color(UiTheme.INK, 0.14)
	_hp_back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hp_holder.add_child(_hp_back)
	_hp_back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_hp_fill = ColorRect.new()
	_hp_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hp_holder.add_child(_hp_fill)
	_hp_fill.size = Vector2(PH.HUD_HEALTH_BAR_WIDTH, 14)
	_hp_text = _ink_label(19, HORIZONTAL_ALIGNMENT_LEFT)
	_hp_row.add_child(_hp_text)
	_info = _ink_label(18, HORIZONTAL_ALIGNMENT_LEFT, UiTheme.INK_SOFT)
	status_col.add_child(_info)

	# Weapon / ammo / gadget panel, bottom right (hunters and the armed Last Stand prop).
	_ammo_panel = _hud_panel("sticker")
	_ammo_panel.visible = false
	add_child(_ammo_panel)
	_ammo_panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	_ammo_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_ammo_panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_ammo_panel.offset_right = -16
	_ammo_panel.offset_bottom = -16
	var ammo_col := VBoxContainer.new()
	ammo_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ammo_col.add_theme_constant_override("separation", 0)
	_ammo_panel.add_child(ammo_col)
	var ammo_row := HBoxContainer.new()
	ammo_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ammo_row.alignment = BoxContainer.ALIGNMENT_END
	ammo_row.add_theme_constant_override("separation", 6)
	ammo_col.add_child(ammo_row)
	_ammo_big = _label(46, HORIZONTAL_ALIGNMENT_RIGHT)
	_ammo_big.label_settings = UiTheme.marker_settings(48, UiTheme.INK)
	ammo_row.add_child(_ammo_big)
	_ammo_max = _ink_label(23, HORIZONTAL_ALIGNMENT_LEFT, UiTheme.INK_SOFT)
	_ammo_max.size_flags_vertical = Control.SIZE_SHRINK_END
	ammo_row.add_child(_ammo_max)
	_ammo_name = _ink_label(18, HORIZONTAL_ALIGNMENT_RIGHT)
	ammo_col.add_child(_ammo_name)
	_ammo_extra = _ink_label(17, HORIZONTAL_ALIGNMENT_RIGHT, UiTheme.INK_SOFT)
	ammo_col.add_child(_ammo_extra)

	# Small night-only flashlight charge bar in the bottom-right corner.
	_battery_box = ColorRect.new()
	_battery_box.color = Color(UiTheme.INK, 0.85) # (1.32.0) a strip of paper taped on, like the rest of the HUD
	_battery_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_battery_box.visible = false
	add_child(_battery_box)
	var paper := Panel.new()
	paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	paper.add_theme_stylebox_override("panel", UiTheme.tape_box(6, 4))
	paper.show_behind_parent = true
	_battery_box.add_child(paper)
	paper.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	paper.offset_left = -10
	paper.offset_top = -7
	paper.offset_right = 10
	paper.offset_bottom = 7
	_battery_box.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	_battery_box.offset_left = -232
	_battery_box.offset_top = -184
	_battery_box.offset_right = -18
	_battery_box.offset_bottom = -164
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
	_battery_label.offset_left = -232
	_battery_label.offset_top = -206
	_battery_label.offset_right = -18
	_battery_label.offset_bottom = -186

	_lobby = LobbyBoard.new()
	_lobby.game = game
	_lobby.visible = false
	add_child(_lobby)
	_lobby.position = Vector2(24, 24)
	_strip = LobbyBoard.Strip.new()
	_strip.game = game
	_strip.visible = false
	add_child(_strip)


	_feed = VBoxContainer.new()
	_feed.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_feed)
	_feed.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_feed.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_feed.offset_right = -20
	_feed.offset_top = 104 # below the top bar, so long help lines never run into it
	_feed.add_theme_constant_override("separation", 4)


	_build_loading_card()
	_build_results()
	if Net.args.has("hold-results"): # screenshot hook: a sample results screen (--hold-results=N: N rows)
		var sample: Array = [["Shot", 940, 1], ["Bot Ada", 810, 2], ["Bot Bix", 455, 3], ["Bot Cleo", 300, 4],
			["Bot Dex", 120, 5]]
		var rows := clampi(int(str(Net.args["hold-results"])), 0, PH.MAX_PLAYERS) if str(Net.args["hold-results"]).is_valid_int() else 0
		for i in range(sample.size(), rows):
			sample.append(["Bot %d" % (i + 1), maxi(100 - i * 6, 0), 100 + i])
		set_match_results({"result": "Time's up - the props survived!",
			"mvp": {"name": "Shot", "score": 940, "finds": 3, "taunts": 7, "survived": 312.0,
				"id": multiplayer.get_unique_id(), "form": int(Net.args.get("hold-results-form", 3))},
			"stats": [["Most finds", "Bot Ada", "5 finds"], ["Longest hidden", "Shot", "5:12"],
				["Most taunts", "Shot", "7 taunts"], ["Most fakes shot", "Bot Bix", "11 fakes"]],
			"scores": sample})
	if Net.args.has("hold-loading"): # screenshot hook: keep the map-change card up
		show_loading.call_deferred(int(game.map_id), bool(game.night))

	if Net.args.has("hide-hud"): # screenshot/debug hook
		visible = false


## "Setting up the House..." card shown while a windowed peer rebuilds the map (game._rebuild_soon).
func _build_loading_card() -> void:
	_loading = MomentCards.LoadingCard.new()
	_loading.visible = false
	add_child(_loading)


## MATCH_OVER: a kraft board with the MVP index card, the match's best-of rows and the final scores.
func _build_results() -> void:
	_results_root = CenterContainer.new()
	_results_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_results_root.visible = false
	add_child(_results_root)
	_results_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var card := PanelContainer.new()
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_theme_stylebox_override("panel", UiTheme.card("kraft", false, 34, 28))
	_results_root.add_child(card)
	_results_card = card
	_results_body = VBoxContainer.new()
	_results_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_results_body.add_theme_constant_override("separation", 14)
	card.add_child(_results_body)


func set_match_results(d: Dictionary) -> void:
	_results = d
	for c in _results_body.get_children():
		_results_body.remove_child(c)
		c.queue_free()
	if d.is_empty():
		return
	var head := VBoxContainer.new()
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_theme_constant_override("separation", 4)
	_results_body.add_child(head)
	var title := Label.new()
	var fought: bool = d.has("fight")
	title.text = "Match over" if not fought else PH.MODE_NAMES[int(d["fight"])]
	title.label_settings = UiTheme.marker_settings(46, UiTheme.INK)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(title)
	head.add_child(UiTheme.dymo_label(str(d.get("result", "")).to_upper(), 16, UiTheme.DYMO, Control.SIZE_SHRINK_CENTER))

	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 26)
	_results_body.add_child(row)

	# MVP: their photo, with the disguise that hid them longest, pinned at a slight tilt.
	var mvp: Dictionary = d.get("mvp", {})
	var holder := Control.new()
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.custom_minimum_size = Vector2(336, 440)
	row.add_child(holder)
	var mcard := PanelContainer.new()
	mcard.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mcard.add_theme_stylebox_override("panel", _index_style(UiTheme.RED, 14))
	mcard.position = Vector2(8, 6)
	mcard.size = Vector2(320, 424)
	mcard.pivot_offset = mcard.size * 0.5
	mcard.rotation = deg_to_rad(-2.5)
	mcard.set_meta("rest_rotation", mcard.rotation) # slap_in settles back to this tilt
	holder.add_child(mcard)
	var mcol := VBoxContainer.new()
	mcol.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mcol.add_theme_constant_override("separation", 3)
	mcard.add_child(mcol)
	if DisplayServer.get_name() != "headless" and not mvp.is_empty():
		var photo := MomentCards.WinnerPhoto.new()
		var ids := Net.players.keys()
		ids.sort()
		photo.build(maxi(ids.find(int(mvp.get("id", 0))), 0), int(mvp.get("form", -1)), Vector2(292, 246),
			game.get_player(int(mvp.get("id", 0))).wear if game.get_player(int(mvp.get("id", 0))) else 0, mvp.get("shirt", Color(0, 0, 0, 0)))
		mcol.add_child(photo)
		var tag := UiTheme.dymo_label("MATCH MVP", 17, UiTheme.RED)
		tag.position = Vector2(6, 6)
		photo.add_child(tag)
	var mname := Label.new()
	mname.text = str(mvp.get("name", "-"))
	mname.label_settings = UiTheme.marker_settings(38, UiTheme.INK)
	mname.clip_text = true
	mname.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mcol.add_child(mname)
	var pts := Label.new()
	pts.text = "%d points" % int(mvp.get("score", 0))
	pts.label_settings = UiTheme.marker_settings(28, UiTheme.RED)
	pts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mcol.add_child(pts)
	var surv := int(float(mvp.get("survived", 0.0)))
	var facts := "%s  ·  %s  ·  %d:%02d hidden" % [PH.plural(int(mvp.get("finds", 0)), "find"),
		PH.plural(int(mvp.get("taunts", 0)), "taunt"), surv / 60, surv % 60]
	if int(mvp.get("form", -1)) >= 0:
		facts += "\nbest disguise: %s" % PropLibrary.prop_name(int(mvp["form"]))
	if fought:
		facts = "%s  ·  %s  ·  %s" % [PH.plural(int(mvp.get("finds", 0)), "kill"), PH.plural(int(mvp.get("deaths", 0)), "death"),
			PH.plural(int(mvp.get("taunts", 0)), "assist")]
	mcol.add_child(_plain_label(facts, 18, UiTheme.INK_SOFT))
	_results_mvp = mcard

	# Best-of rows: ruled paper strips.
	var stats_col := VBoxContainer.new()
	stats_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stats_col.custom_minimum_size.x = 330
	stats_col.add_theme_constant_override("separation", 8)
	row.add_child(stats_col)
	stats_col.add_child(UiTheme.dymo_label("BEST OF THE MATCH", 15, UiTheme.DYMO, Control.SIZE_SHRINK_BEGIN))
	for s: Array in d.get("stats", []):
		var strip := PanelContainer.new()
		strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		strip.add_theme_stylebox_override("panel", _strip_style(false))
		stats_col.add_child(strip)
		var sc := VBoxContainer.new()
		sc.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sc.add_theme_constant_override("separation", 0)
		strip.add_child(sc)
		sc.add_child(_plain_label(str(s[0]).to_upper(), 13, UiTheme.INK_SOFT))
		var line := HBoxContainer.new()
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sc.add_child(line)
		var who := Label.new()
		who.text = str(s[1]) if str(s[1]) != "" else "nobody"
		who.label_settings = UiTheme.marker_settings(21, UiTheme.INK if str(s[1]) != "" else UiTheme.INK_SOFT)
		who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		who.clip_text = true
		who.mouse_filter = Control.MOUSE_FILTER_IGNORE
		line.add_child(who)
		line.add_child(_plain_label(str(s[2]), 18, UiTheme.INK, HORIZONTAL_ALIGNMENT_RIGHT))

	# Final scores: one ruled row each, the winner on fluoro, your row underlined in red.
	var score_col := VBoxContainer.new()
	score_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	score_col.custom_minimum_size.x = 280
	score_col.add_theme_constant_override("separation", 4)
	row.add_child(score_col)
	score_col.add_child(UiTheme.dymo_label("FINAL SCORES" if not fought else "SCORE  ·  KILLS / DEATHS", 15, UiTheme.DYMO, Control.SIZE_SHRINK_BEGIN))
	var all_scores: Array = d.get("scores", [])
	# Past 8 players the rows go into two columns with a smaller font, so 16 still fit the card.
	var two_cols := all_scores.size() > 8
	var font := 16 if two_cols else 19
	var cols := HBoxContainer.new()
	cols.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cols.add_theme_constant_override("separation", 8)
	score_col.add_child(cols)
	var col_boxes: Array[VBoxContainer] = []
	for i in (2 if two_cols else 1):
		var vb := VBoxContainer.new()
		vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		vb.add_theme_constant_override("separation", 3 if two_cols else 4)
		vb.custom_minimum_size.x = 230 if two_cols else 280
		cols.add_child(vb)
		col_boxes.append(vb)
	var per_col := ceili(all_scores.size() / float(col_boxes.size()))
	var rank := 0
	for e: Array in all_scores:
		rank += 1
		var me_row := int(e[2]) == multiplayer.get_unique_id()
		var strip := PanelContainer.new()
		strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		strip.add_theme_stylebox_override("panel", _strip_style(rank == 1, me_row))
		col_boxes[mini((rank - 1) / maxi(per_col, 1), col_boxes.size() - 1)].add_child(strip)
		var line := HBoxContainer.new()
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		line.add_theme_constant_override("separation", 10)
		strip.add_child(line)
		var num := Label.new()
		num.text = "%d." % rank
		num.label_settings = UiTheme.marker_settings(font + 1, UiTheme.RED if rank == 1 else UiTheme.INK_SOFT)
		num.custom_minimum_size.x = 34 if two_cols else 30
		num.mouse_filter = Control.MOUSE_FILTER_IGNORE
		line.add_child(num)
		var nm := _plain_label(str(e[0]) + ("  (you)" if me_row else ""), font,
			UiTheme.INK if not fought or int(e[3]) == 0 else PH.SIDE_COLORS[int(e[3])].darkened(0.25))
		nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		nm.clip_text = true
		line.add_child(nm)
		line.add_child(_plain_label(str(int(e[1])), font, UiTheme.INK, HORIZONTAL_ALIGNMENT_RIGHT))
		if fought:
			var kd := _plain_label("%d / %d" % [int(e[4]), int(e[5])], font, UiTheme.INK_SOFT, HORIZONTAL_ALIGNMENT_RIGHT)
			kd.custom_minimum_size.x = 58
			line.add_child(kd)
	if MapBuilder.count() > 1: # (1.32.0: after prop hunt too, the next game and its map)
		var vote := FightHud.MapVote.new()
		vote.game = game
		_results_body.add_child(vote)
	print("[PH] %s: results card: %d score row(s) in %d column(s)" % [Net.local_name, all_scores.size(), col_boxes.size()])


func _card_sound() -> void:
	Sfx.play_ui(self, "ui_card", -2.0)


## An index card: paper with a coloured marker stripe on top and a soft shadow.
func _index_style(color: Color, pad := 9) -> StyleBoxFlat:
	var st := StyleBoxFlat.new()
	st.bg_color = UiTheme.PAPER
	st.set_content_margin_all(pad)
	st.content_margin_top = pad + 4
	st.border_width_top = 7
	st.border_color = color
	st.shadow_color = Color(0, 0, 0, 0.35)
	st.shadow_size = 4
	st.shadow_offset = Vector2(3, 4)
	return st


## A ruled paper strip (results rows): fluoro for the winner, red underline for your own row.
func _strip_style(first := false, mine := false) -> StyleBoxFlat:
	var st := StyleBoxFlat.new()
	st.bg_color = UiTheme.PAPER.lerp(UiTheme.FLUORO, 0.55) if first else UiTheme.PAPER
	st.content_margin_left = 10
	st.content_margin_right = 10
	st.content_margin_top = 4
	st.content_margin_bottom = 5
	st.border_width_bottom = 3 if mine else 2
	st.border_color = UiTheme.RED if mine else UiTheme.BLUE.lerp(UiTheme.PAPER, 0.45)
	st.shadow_color = Color(0, 0, 0, 0.22)
	st.shadow_size = 2
	st.shadow_offset = Vector2(1, 2)
	return st


func show_loading(map_id: int, night: bool) -> void:
	if _loading_tween:
		_loading_tween.kill()
	_joining = false
	_loading.show_map(map_id, night)
	_loading.modulate.a = 1.0
	_loading.visible = true
	_loading_shown_ms = Time.get_ticks_msec()
	print("[PH] %s: loading card (%s)" % [Net.local_name, MapBuilder.map_name(map_id)])


## Fade the card out; it stays at least PH.LOADING_CARD_MIN so it never just flickers.
func hide_loading() -> void:
	if _loading_tween:
		_loading_tween.kill()
	var wait := maxf(PH.LOADING_CARD_MIN - (Time.get_ticks_msec() - _loading_shown_ms) / 1000.0, 0.0)
	_loading_tween = _loading.create_tween()
	_loading_tween.tween_interval(wait)
	_loading_tween.tween_property(_loading, "modulate:a", 0.0, 0.35)
	_loading_tween.tween_callback(func() -> void: _loading.visible = false)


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
	panel.add_theme_stylebox_override("panel", UiTheme.card("kraft", false, 28, 26))
	_board_root.add_child(panel)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	panel.add_child(box)

	var top := HBoxContainer.new()
	box.add_child(top)
	var title := Label.new()
	title.text = "Scoreboard"
	title.label_settings = UiTheme.marker_settings(34, UiTheme.INK)
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(title)
	var hint := _plain_label("hold Tab", 16, UiTheme.INK_SOFT, HORIZONTAL_ALIGNMENT_RIGHT)
	hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(hint)

	var sep := ColorRect.new()
	sep.color = Color(UiTheme.RED, 0.75)
	sep.custom_minimum_size = Vector2(0, 2)
	sep.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(sep)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 8)
	box.add_child(header)
	_board_cell(header, 6, "", HORIZONTAL_ALIGNMENT_LEFT, UiTheme.INK, 14)
	_board_cell(header, 24, "", HORIZONTAL_ALIGNMENT_CENTER, UiTheme.INK, 14)
	_board_cell(header, 240, "PLAYER", HORIZONTAL_ALIGNMENT_LEFT, UiTheme.INK_SOFT, 15, true)
	_board_cell(header, 90, "TEAM", HORIZONTAL_ALIGNMENT_LEFT, UiTheme.INK_SOFT, 15)
	_board_cell(header, 64, "SCORE", HORIZONTAL_ALIGNMENT_RIGHT, UiTheme.INK_SOFT, 15)
	_board_cell(header, 64, "FINDS", HORIZONTAL_ALIGNMENT_RIGHT, UiTheme.INK_SOFT, 15)
	_board_cell(header, 64, "DEATHS", HORIZONTAL_ALIGNMENT_RIGHT, UiTheme.INK_SOFT, 15)
	_board_cell(header, 64, "TAUNTS", HORIZONTAL_ALIGNMENT_RIGHT, UiTheme.INK_SOFT, 15)
	_board_cell(header, 72, "PING", HORIZONTAL_ALIGNMENT_RIGHT, UiTheme.INK_SOFT, 15)

	_board_rows = VBoxContainer.new()
	_board_rows.add_theme_constant_override("separation", 3)
	box.add_child(_board_rows)


## A self-sizing HUD card (UiTheme.card kind: paper, paper_tape, sticker, kraft).
func _hud_panel(kind: String) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel", UiTheme.card(kind, true, 18, 12 if kind != "paper_tape" else 20))
	return panel


## A label for text on a paper/cardboard panel: ink, no outline.
func _ink_label(font_size: int, align: HorizontalAlignment, color := UiTheme.INK) -> Label:
	var l := _label(font_size, align)
	l.label_settings.font_color = color
	l.label_settings.outline_size = 0
	return l


## A plain (non-outlined-to-death) label for the scoreboard and award cards.
func _plain_label(text: String, size: int, color: Color, align := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := Label.new()
	var ls := LabelSettings.new()
	ls.font_size = size
	ls.font_color = color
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
	chip.add_theme_stylebox_override("normal", UiTheme.dymo_box(5, 0, color))
	chip.add_theme_color_override("font_color", UiTheme.PAPER)
	chip.add_theme_font_size_override("font_size", 12)
	chip.text = text
	chip.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return chip


## The round gave this much experience (game.gd _earned).
## A flashbang (1.32.0): the screen goes white, holds, then clears. `k` 0..1 (how straight and how near).
func flashed(k: float) -> void:
	if _flash_white == null:
		_flash_white = ColorRect.new()
		_flash_white.color = Color(1.0, 1.0, 0.97)
		_flash_white.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_flash_white)
		_flash_white.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if _flash_tween:
		_flash_tween.kill()
	_flash_white.modulate.a = maxf(_flash_white.modulate.a, clampf(k * 1.3, 0.35, 1.0))
	_flash_white.show()
	_flash_tween = create_tween()
	_flash_tween.tween_interval(PH.FLASH_TIME * 0.35 * k)
	_flash_tween.tween_property(_flash_white, "modulate:a", 0.0, PH.FLASH_TIME * 0.65 * k + 0.3).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_SINE)
	_flash_tween.tween_callback(_flash_white.hide)


var _flash_white: ColorRect
var _flash_tween: Tween


func earned(from: int, to: int) -> void:
	_level_card.earned(from, to)
	xp_bar.earned(from, to)


func _create_board_row(id: int) -> void:
	var row := PanelContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var st := StyleBoxFlat.new()
	st.bg_color = UiTheme.PAPER
	st.content_margin_left = 0
	st.content_margin_right = 8
	st.content_margin_top = 4
	st.content_margin_bottom = 4
	st.border_width_bottom = 1
	st.border_color = Color(UiTheme.BLUE, 0.35) # ruled paper
	st.shadow_color = Color(0, 0, 0, 0.22)
	st.shadow_size = 1
	st.shadow_offset = Vector2(1, 2)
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
	var alive := _board_cell(h, 24, "", HORIZONTAL_ALIGNMENT_CENTER, UiTheme.INK, 18)
	var name_box := HBoxContainer.new()
	name_box.custom_minimum_size.x = 240
	name_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_box.add_theme_constant_override("separation", 6)
	h.add_child(name_box)
	var name := _plain_label("", 20, UiTheme.INK)
	name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name.clip_text = true
	name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	name_box.add_child(name)
	var level := _board_chip("", UiTheme.GREEN)
	level.visible = false
	name_box.add_child(level)
	var badge := LevelBadge.new(1, 30.0)
	badge.visible = false
	badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	name_box.add_child(badge)
	name_box.move_child(badge, 0)
	var host := _board_chip("HOST", UiTheme.DYMO)
	host.visible = false
	name_box.add_child(host)
	var you := _board_chip("YOU", UiTheme.BLUE)
	you.visible = false
	name_box.add_child(you)
	var team := _board_cell(h, 90, "", HORIZONTAL_ALIGNMENT_LEFT, UiTheme.INK, 15)
	var score := _board_cell(h, 64, "0", HORIZONTAL_ALIGNMENT_RIGHT, UiTheme.INK, 20)
	var finds := _board_cell(h, 64, "0", HORIZONTAL_ALIGNMENT_RIGHT, UiTheme.INK, 20)
	var deaths := _board_cell(h, 64, "0", HORIZONTAL_ALIGNMENT_RIGHT, UiTheme.INK, 20)
	var taunts := _board_cell(h, 64, "0", HORIZONTAL_ALIGNMENT_RIGHT, UiTheme.INK, 20)
	var ping := _board_cell(h, 72, "-", HORIZONTAL_ALIGNMENT_RIGHT, UiTheme.INK_SOFT, 16)

	_board_row_nodes[id] = row
	_board_row_labels[id] = {"bar": bar, "alive": alive, "name": name, "level": level, "badge": badge, "host": host, "you": you,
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
	var team_color := UiTheme.RED if p.team == PH.Team.HUNTER else UiTheme.GREEN
	if not playing:
		team_color = UiTheme.INK_SOFT
	var bar: ColorRect = labels["bar"]
	bar.color = team_color
	var alive: Label = labels["alive"]
	var name: Label = labels["name"]
	name.text = str(p.display_name)
	name.label_settings.font_color = UiTheme.INK
	var level: Label = labels["level"]
	level.visible = false # (1.31.0: the badge says it)
	var badge: LevelBadge = labels["badge"]
	badge.visible = Progress.level_in(p.wear) > 0
	badge.level = maxi(Progress.level_in(p.wear), 1)
	badge.tooltip_text = "Level %d, %s" % [badge.level, Progress.rank_name(badge.level)]
	var host: Label = labels["host"]
	host.visible = p.peer_id == 1
	var you: Label = labels["you"]
	you.visible = is_me
	var team: Label = labels["team"]
	# nobody has a team before the first round: "LOBBY" there, "SPECTATOR" for a mid-round joiner
	team.text = PH.team_name(p.team).to_upper() if playing else ("AWAY" if p.away else ("LOBBY" if game.phase == PH.Phase.LOBBY else "SPECTATOR"))
	team.label_settings.font_color = team_color
	if playing and p.alive:
		alive.text = "●"
		alive.label_settings.font_color = UiTheme.GREEN
	elif playing:
		alive.text = "✕"
		alive.label_settings.font_color = UiTheme.RED
	else:
		alive.text = "–"
		alive.label_settings.font_color = UiTheme.INK_SOFT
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
	# your own row is highlighted with a fluoro marker; the others alternate paper shades
	st.bg_color = UiTheme.FLUORO.lerp(UiTheme.PAPER, 0.35) if is_me else UiTheme.PAPER.darkened(0.0 if index % 2 == 0 else 0.04)
	row.modulate = Color(1, 1, 1, 1.0 if (not playing or p.alive) else 0.7)


## Server award list: shown as cards at the round end (see _make_round_cards).
func set_awards(items: Array) -> void:
	_awards = items
	_awards_text = "-"


## The cards down the left edge: the server's awards, and what the recap under the result adds to them
## ("Round MVP: Bo with 4 points this round"). The survivors are not listed: the camera names them.
func _make_round_cards(recap: String) -> void:
	if recap == _awards_text:
		return
	_awards_text = recap
	for c in _awards_cards.get_children():
		_awards_cards.remove_child(c)
		c.queue_free()
	var kinds := {}
	for a in _awards:
		kinds[str((a as Dictionary).get("award", ""))] = true
		_awards_cards.add_child(_make_award_card(a as Dictionary))
	for line in recap.split("\n", false):
		var title := line.get_slice(":", 0)
		if title == "Survivors" or (title == "Best hunter" and kinds.has("sharpshooter")) \
				or (title == "Taunt master" and kinds.has("loudmouth")) \
				or _awards_cards.get_child_count() >= 6: # (Decoy magnet is the hunter who shot fakes, Decoy master the prop that fooled one)
			continue
		var who := line.substr(title.length() + 1).strip_edges()
		var detail := ""
		for mark in [" (", " with ", " sniped ", " held out "]: # "Ghost: Bo (never hit)", "Last Stand: Cy sniped 2 hunters"
			var at := who.rfind(mark)
			if at > 0:
				detail = who.substr(at).strip_edges().trim_prefix("(").trim_suffix(")").trim_prefix("with ")
				who = who.substr(0, at)
				break
		_awards_cards.add_child(_make_award_card({"award": "", "title": title, "name": who, "detail": detail}))


func _make_award_card(a: Dictionary) -> PanelContainer:
	var kind := str(a.get("award", ""))
	var color := _award_color(kind)
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.custom_minimum_size = Vector2(212, 80)
	var st := StyleBoxFlat.new() # an index card with a coloured marker stripe
	st.bg_color = UiTheme.PAPER
	st.set_content_margin_all(9)
	st.content_margin_top = 12
	st.border_width_top = 5
	st.border_color = color
	st.shadow_color = Color(0, 0, 0, 0.35)
	st.shadow_size = 3
	st.shadow_offset = Vector2(2, 3)
	panel.add_theme_stylebox_override("panel", st)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 0)
	panel.add_child(box)
	box.add_child(_plain_label(str(a.get("title", "")).to_upper(), 14, color))
	var name := Label.new()
	name.text = str(a.get("name", ""))
	name.label_settings = UiTheme.marker_settings(24, UiTheme.INK)
	name.mouse_filter = Control.MOUSE_FILTER_IGNORE
	name.clip_text = true
	name.custom_minimum_size.x = 194
	box.add_child(name)
	var detail := _plain_label(str(a.get("detail", "")), 16, UiTheme.INK_SOFT)
	detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(detail)
	return panel


func _award_color(kind: String) -> Color:
	match kind:
		"best_hider":
			return UiTheme.GREEN
		"sharpshooter":
			return UiTheme.RED
		"loudmouth":
			return Color(0.45, 0.25, 0.62)
		"decoy_master":
			return UiTheme.BLUE
		"close_call":
			return Color(0.85, 0.35, 0.1)
		"long_snipe":
			return Color(0.2, 0.45, 0.35)
	return Color(0.75, 0.45, 0.05)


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


## Owner: someone shot us from `dir` (world space, towards the shooter).
func damage_from(dir: Vector3) -> void:
	if Vector2(dir.x, dir.z).length() < 0.01:
		return
	_dmg_marks.append([dir.normalized(), Time.get_ticks_msec()])
	print("[PH] damage direction marker")


func _draw_damage() -> void:
	var me: Node = game.local_player()
	if me == null or me.camera == null:
		return
	var now := Time.get_ticks_msec()
	var center := _dmg_view.size * 0.5
	var radius := minf(_dmg_view.size.x, _dmg_view.size.y) * 0.17
	var keep: Array = []
	for m: Array in _dmg_marks:
		var a := 1.0 - float(now - int(m[1])) / 1400.0
		if a <= 0.0:
			continue
		keep.append(m)
		var local: Vector3 = me.camera.global_transform.basis.inverse() * (m[0] as Vector3)
		var ang := atan2(local.x, -local.z) - PI * 0.5
		_dmg_view.draw_arc(center, radius, ang - 0.32, ang + 0.32, 20, Color(0, 0, 0, 0.45 * a), 11.0, true)
		_dmg_view.draw_arc(center, radius, ang - 0.3, ang + 0.3, 20, Color(1.0, 0.2, 0.14, 0.9 * a), 7.0, true)
	_dmg_marks = keep


## Apply the Esc menu crosshair preset; only restyles when the colour or size changed.
func _apply_crosshair() -> void:
	var color_name := Settings.crosshair_color
	var size := clampf(Settings.crosshair_size, PH.CROSSHAIR_SIZE_MIN, PH.CROSSHAIR_SIZE_MAX)
	if color_name == _cross_color and is_equal_approx(size, _cross_size):
		return
	_cross_color = color_name
	_cross_size = size
	_cross.color = Settings.crosshair_rgb()
	_cross.big = size
	print("[PH] crosshair: %s %.2fx" % [color_name, size])


func add_feed(text: String, kind := "info") -> void:
	var l := RichTextLabel.new()
	l.bbcode_enabled = true
	l.fit_content = true
	l.scroll_active = false
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.size_flags_horizontal = Control.SIZE_SHRINK_END
	l.add_theme_font_size_override("normal_font_size", 18)
	l.add_theme_font_size_override("bold_font_size", 18)
	l.add_theme_stylebox_override("normal", UiTheme.tape_box(16, 4))
	var color := UiTheme.INK
	match kind: # finds are green, sniper kills red, everything else plain ink
		"find":
			color = UiTheme.GREEN
		"snipe":
			color = UiTheme.RED
	l.add_theme_color_override("default_color", color)
	var chip := ""
	if text.begins_with("["):
		var close := text.find("]")
		if close > 1:
			var tag := text.substr(1, close - 1)
			var chip_color := _feed_tag_color(tag)
			if chip_color.a > 0.0:
				chip = "[bgcolor=#%s] [color=#ffffff][b]%s[/b][/color] [/bgcolor]   " % [
					chip_color.to_html(false), tag.to_upper()]
				text = text.substr(close + 1).strip_edges()
	l.text = "%s%s" % [chip, text]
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
			_cross.hit("kill" if kind == "kill" else "hit")
		"laststand", "laststand_you", "laststand_late":
			var me: Node = game.local_player()
			# The centrepiece gets a centre-screen banner and a gold edge flare for everyone
			# (before: a notice line and a feed entry, easy to miss mid-fight; polish 1.15.0).
			# (The banner replaces the old notice line, which sat on top of it.)
			var sub := "The last prop has a sniper!"
			if kind == "laststand_you":
				sub = "You have the sniper!"
			elif me and me.team == PH.Team.HUNTER:
				sub = "The last prop has a sniper - careful!"
			print("[PH] %s: LAST STAND banner (%s)" % [Net.local_name, sub])
			_intro_left = 0.0
			_intro.visible = false
			_cards.last_stand(sub, kind == "laststand_late")
		"hurt":
			_pulse_damage(1.0, 0.45)
		_ when kind.begins_with("penalty:"):
			_pulse_damage(0.45, 0.3)
			_penalty.text = "-%s HP  FAKE" % kind.get_slice(":", 1)
			_penalty.modulate.a = 1.0
			var pt := _penalty.create_tween()
			pt.tween_interval(0.35)
			pt.tween_property(_penalty, "modulate:a", 0.0, 0.45)
			_cross.hit("fake")


var _damage_tween: Tween


## Red edge pulse: `strength` 1 for a real hit, less for a self-inflicted fake-prop penalty.
func _pulse_damage(strength: float, time: float) -> void:
	var m := _damage.material as ShaderMaterial
	var cur: Variant = m.get_shader_parameter("strength") # null until first set
	var now: float = float(cur) if cur != null else 0.0
	if _damage_tween:
		_damage_tween.kill()
	m.set_shader_parameter("strength", maxf(now, strength))
	_damage_tween = create_tween()
	_damage_tween.tween_method(func(v: float) -> void: m.set_shader_parameter("strength", v),
		maxf(now, strength), 0.0, time)


var _watched: Label # "EYES ON YOU": a hunter is aiming straight at this prop
var _watched_for := 0.0
var _watched_logged := false


## Props: show "EYES ON YOU" once a hunter within PH.WATCHED_RANGE has held their aim on us for
## PH.WATCHED_HOLD seconds with a clear line of sight (worked out locally from the hunters'
## synced look). Before, a prop could only guess whether it had been seen (polish pass 1.15.0).
func _update_watched(me: Node, phase: int) -> void:
	if _watched == null:
		_watched = _label(22, HORIZONTAL_ALIGNMENT_CENTER)
		# Marker font with a dark outline like the other banners: the plain 22 px label was hard to
		# read against a bright sky (seen in the 4K play-test shots).
		_watched.label_settings = UiTheme.marker_settings(34, Color(1.0, 0.5, 0.22), 8, UiTheme.INK)
		_watched.text = "EYES ON YOU"
		_watched.modulate = Color(1.0, 1.0, 1.0, 0.0)
		add_child(_watched)
		_watched.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
		_watched.offset_top = 118
		_watched.offset_left = -200
		_watched.offset_right = 200
	var on := false
	if me.alive and me.team == PH.Team.PROP and not me.armed and phase == PH.Phase.HUNTING:
		var size := PropLibrary.size(me.current_form())
		var target: Vector3 = me.global_position + Vector3.UP * size.y * 0.5
		var radius := maxf(Vector2(size.x, size.z).length() * 0.5, size.y * 0.5) + 0.25
		var space: PhysicsDirectSpaceState3D = me.get_world_3d().direct_space_state
		for h: Node in game.all_players():
			if h == me or not h.alive or h.team != PH.Team.HUNTER:
				continue
			var eye: Vector3 = h.head.global_position
			var to := target - eye
			var dist := to.length()
			if dist > PH.WATCHED_RANGE or dist < 0.5:
				continue
			var look: Vector3 = h.sync_look
			var fwd := Basis.from_euler(Vector3(look.x, look.y, 0.0)) * Vector3.FORWARD
			if fwd.angle_to(to) > atan(radius / dist) + deg_to_rad(2.0):
				continue
			var q := PhysicsRayQueryParameters3D.create(eye, target, PH.LAYER_WORLD, [me.get_rid(), h.get_rid()])
			var hit := space.intersect_ray(q)
			if hit.is_empty() or hit["collider"] == me:
				on = true
				break
	on = on or (Net.args.has("hold-watched") and me.team == PH.Team.PROP and me.alive) # debug: screenshots
	_watched_for = _watched_for + get_process_delta_time() if on else 0.0
	var show := _watched_for >= PH.WATCHED_HOLD
	if show and not _watched_logged:
		_watched_logged = true
		print("[PH] %s: eyes on you (a hunter is aiming at this prop)" % Net.local_name)
	if not on:
		_watched_logged = false
	var pulse := 0.9 + 0.1 * sin(Time.get_ticks_msec() * 0.012) # was 0.5-1.0: too see-through over a bright sky
	_watched.modulate.a = move_toward(_watched.modulate.a, pulse if show else 0.0, get_process_delta_time() * 6.0)


## A Last Stand sniper fired: mark where the shot came from for a couple of seconds.
func show_sniper_reveal(pos: Vector3) -> void:
	var me: Node = game.local_player()
	if me == null or me.team != PH.Team.HUNTER:
		return
	_duel.shot(pos)
	print("[PH] %s: sniper revealed by the shot" % Net.local_name)


## Hunters heard something at this place (Mischief.mark): an arrow when it is out of the picture.
func heard(at: Vector3, time: float, big: bool) -> void:
	_heard.heard(at, time, big)


## The last minute: quiet props are called out more often (TauntClock). The loudspeaker says "one minute" with it.
func last_call() -> void:
	var me: Node = game.local_player()
	if me == null or _cards.stand_up():
		return
	_intro_left = 3.0
	_intro.text = "LAST CALL\n" + ("Stay quiet for %d seconds and you are heard" if me.alive and me.team == PH.Team.PROP
		else "Quiet props are heard every %d seconds now") % roundi(PH.LAST_CALL_INTERVAL)
	_intro.label_settings.font_color = UiTheme.ORANGE


## Something big is written across the picture: small labels in the world wait.
func covered() -> bool:
	return _cards != null and _cards.stand_up()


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


## What the voice of the map is saying (MapSounds), for `seconds`. An empty text takes it away.
func caption(who: String, text: String, seconds: float) -> void:
	if _caption_tween and _caption_tween.is_valid():
		_caption_tween.kill()
	_caption_tween = _caption.create_tween()
	if text == "":
		_caption_tween.tween_property(_caption, "modulate:a", 0.0, 0.3)
		return
	_caption.text = "[center][color=#ffcf4d]%s:[/color] %s[/center]" % [who, text]
	_caption_tween.tween_property(_caption, "modulate:a", 1.0, 0.25)
	_caption_tween.tween_interval(seconds)
	_caption_tween.tween_property(_caption, "modulate:a", 0.0, 0.5)


func notice(text: String) -> void:
	_notice.text = text
	_notice.modulate.a = 1.0
	_notice_phase = game.phase
	if _notice_tween:
		_notice_tween.kill()
	_notice_tween = _notice.create_tween()
	_notice_tween.tween_interval(clampf(text.length() * 0.05, 2.0, 5.0)) # (long enough to read it)
	_notice_tween.tween_property(_notice, "modulate:a", 0.0, 0.6)


const TEXT_MID := 274.0 # half the width of the middle column under the waiting board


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
		_top_panel.visible = false
		_lobby.visible = false
		_strip.visible = false
		_status_panel.visible = false
		_ammo_panel.visible = false
		_recap_panel.visible = false
		_vote_panel.visible = false
		_low_hp.visible = false
		_cross.on = false
		_cross.ghost = false
		_picks.on = false
		_scope.visible = false
		_blind.visible = false
		_cards.visible = false
		_vote.visible = false
		_board_root.visible = false
		_awards_root.visible = false
		_battery_box.visible = false
		_battery_label.visible = false
		_duel.visible = false
		_watching.visible = false
		_center.text = ""
		if not game.map_is_built() and not game.waits_for_map(): # (the card of the map that is being set up stays)
			return
		_loading.show_join("Official server" if Net.joining_official else Net.join_target, int(maxf(Net.join_elapsed, 0.0)),
			_wait_tip(_join_tip))
		_loading.modulate.a = 1.0
		_loading.visible = true
		_joining = true
		return
	if _joining and not game.waits_for_map(): # in: the card goes, unless the map is being set up behind it (show_loading)
		_joining = false
		hide_loading()
	if _loading.visible and not _joining and game.phase == PH.Phase.LOBBY:
		_loading.show_hunters(LobbyBoard.next_hunters(game))

	_top_panel.visible = true
	_status_panel.visible = true
	_duel.visible = true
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
		_top.text = "%s  ·  %s  ·  %d player%s" % ["LOBBY" if game.mode == 0 else PH.MODE_NAMES[game.mode].to_upper(), MapBuilder.map_name(game.map_id),
			Net.players.size(), "" if Net.players.size() == 1 else "s"]
		var lines := PackedStringArray()
		var hunt_s: float = MapBuilder.hunt_time(game.map_id) if game.hunt_auto else float(game.hunt_time)
		lines.append("Hide %ds  ·  Hunt %d:%02d%s  ·  1 hunter per %d" % [roundi(game.hide_time), floori(hunt_s / 60.0),
			roundi(hunt_s) % 60, " (+10 s a prop above 4)" if game.hunt_auto else "", game.players_per_hunter])
		if game.mode != 0:
			lines.clear()
			lines.append("Next: %s. %s" % [PH.MODE_NAMES[game.mode], PH.MODE_LINES[game.mode]])
		var modes := PackedStringArray() # what is different about the next round
		if game.mode != 0:
			pass
		elif game.infection:
			lines[lines.size() - 1] = lines[lines.size() - 1].get_slice("  ·  1 hunter per", 0)
			modes.append("INFECTION")
		elif game.found_join:
			modes.append("found props hunt")
		if not game.last_stand_on and not game.infection and game.mode == 0:
			modes.append("no Last Stand")
		if game.night:
			modes.append("night")
		if game.weather != PH.WEATHER_OFF:
			modes.append(PH.weather_name(game.weather))
		if game.low_gravity:
			modes.append("low gravity")
		if not modes.is_empty():
			lines.append("Next round: " + ", ".join(modes))
		var told := MatchRules.told(game.mode, MatchRules.only(game.own_rules, game.mode))
		for i in mini(told.size(), 5):
			lines.append(told[i])
		if told.size() > 5:
			lines.append("and %d more of its own rules (/rules in chat)" % (told.size() - 5))
		if game.party >= 0: # (1.32.0)
			lines.append("Party Mix, game %d of %d: %s" % [game.party + 1, PH.PARTY.size(), PH.PARTY[game.party][3]])
			if not game.party_points.is_empty():
				lines.append("Party points: %s" % game.party_line())
		if game.match_host.mine():
			lines.append("Esc > Match: change the map, the mode and its rules")
		_lobby.update("\n".join(lines), _voices.by_name())
	elif phase == PH.Phase.MATCH_OVER:
		_top.text = "MATCH OVER  ·  lobby in %s" % clock
	else:
		if _known_round != game.round_num: # (the option can change during a round, for the next one)
			_known_round = game.round_num
			if game.infection:
				_infection_round = game.round_num
		_top.text = "%sROUND %d%s  ·  %s  ·  %s" % ["INFECTION " if _infection_round == game.round_num else "",
			game.round_num, " OF %d" % game.match_len if game.match_len > 0 else "", PH.phase_name(phase).to_upper(), clock]
		if phase == PH.Phase.HIDING or phase == PH.Phase.HUNTING:
			var left := 0
			for p in game.all_players():
				if p.alive and p.team == PH.Team.PROP:
					left += 1
			_top.text += "  ·  %d prop%s left" % [left, "" if left == 1 else "s"]
			if left != _props_left_logged and phase == PH.Phase.HUNTING:
				_props_left_logged = left
				print("[PH] %s: HUD props left: %d" % [Net.local_name, left])

	var moments: RoundMoments = game.moments
	var result := ""
	_recap.text = ""
	var show_board := (Input.is_action_pressed("scoreboard") or Net.args.has("hold-scoreboard")) and not chat_open
	var board_was_visible := _board_root.visible
	var fighting: bool = game.gunning()
	if fighting and _notice_phase == PH.Phase.LOBBY and phase != PH.Phase.LOBBY and _notice.modulate.a > 0.0: # (not across the countdown)
		if _notice_tween:
			_notice_tween.kill()
		_notice.modulate.a = 0.0
	_board_root.visible = show_board and not fighting
	if _fight_board.get_parent() == null:
		add_child(_fight_board)
	_fight_board.visible = show_board and fighting and phase != PH.Phase.MATCH_OVER
	if show_board and fighting:
		_center.text = ""
	elif show_board:
		if not board_was_visible or now - _board_refresh_ms >= 250:
			_board_refresh_ms = now
			_refresh_scoreboard()
		_center.text = ""
	elif phase == PH.Phase.ROUND_OVER:
		var parts: PackedStringArray = str(game.status_text).split("\n", true, 1)
		result = parts[0] # the headline card says it
		_center.text = ""
		_make_round_cards(parts[1] if parts.size() > 1 else "")
	elif fighting and phase != PH.Phase.LOBBY:
		_center.text = ""
		if phase == PH.Phase.MATCH_OVER:
			result = ""
	elif phase == PH.Phase.MATCH_OVER:
		_center.text = "" # the top line already says MATCH OVER; keep the summary uncluttered
		result = str(_results.get("result", str(game.status_text).get_slice("\n", 0)))
		_recap.text = "" if not _results.is_empty() else str(game.status_text) # text only without results data
	else:
		_center.text = ""
	var loose := "Click to play  ·  F10 to leave" if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and DisplayServer.get_name() != "headless" and not buy.open else ""
	if loose != "" and not show_board and phase != PH.Phase.LOBBY and phase != PH.Phase.MATCH_OVER:
		_center.text += "\n\n(%s)" % loose
	_new_hint.visible = phase == PH.Phase.LOBBY and _rounds_seen < 2 and not show_board
	if _new_hint.visible and not _hint_logged:
		_hint_logged = true # first two rounds: point new players at the rules
		print("[PH] %s: new-player hint shown" % Net.local_name)

	if fighting:
		_intro_phase = phase
		_banner_phase = phase
	if phase == PH.Phase.HIDING and me.team == PH.Team.PROP and _intro_phase != phase:
		_intro_phase = phase
		_intro_left = 2.5
		_intro.text = "YOU ARE A PROP\nDots mark what you can become - look at one and press %s" % _k("use")
		_intro.label_settings.font_color = UiTheme.FLUORO
		print("[PH] %s: intro (prop)" % Net.local_name)
	elif phase != PH.Phase.HIDING:
		_intro_phase = -1
	if phase == PH.Phase.HUNTING and _banner_phase != phase:
		_banner_phase = phase
		if me.alive and (me.team == PH.Team.HUNTER or me.team == PH.Team.PROP):
			_intro_left = 2.2
			if me.team == PH.Team.HUNTER:
				_intro.text = "THE HUNT IS ON\nFind every prop - fakes hurt you"
				_intro.label_settings.font_color = Color(1.0, 0.45, 0.32)
			else:
				_intro.text = "HUNTERS RELEASED\nStay still, stay hidden"
				_intro.label_settings.font_color = Color(0.5, 0.92, 0.5)
			print("[PH] %s: hunt banner" % Net.local_name)
	elif phase != PH.Phase.HUNTING:
		_banner_phase = -1
	if _intro_left > 0.0:
		_intro_left = maxf(_intro_left - _delta, 0.0)
		_intro.visible = not show_board # the Tab board covers the centre; nothing shows through it
		_intro.modulate.a = clampf(_intro_left / 0.5, 0.0, 1.0)
		if _intro_left <= 0.0:
			_intro.visible = false
	_vote.visible = phase == PH.Phase.ROUND_OVER and MapBuilder.count() > 1 \
		and not show_board and moments.show_vote()
	if _vote.visible:
		var vote_lines := PackedStringArray(["NEXT MAP  -  press %s to vote" % _vote_keys()])
		for i in game.vote_choices():
			var n := int(game.vote_counts.get(i, 0))
			var line := "[%d] %s: %d - %s" % [i + 1, MapBuilder.map_name(game.vote_map(i)), n, MapBuilder.desc(game.vote_map(i))]
			if me.my_vote == i:
				line += "  <- your vote"
			vote_lines.append(line)
		_vote.text = "\n".join(vote_lines)
		_vote_board.update(game.vote_counts, me.my_vote)
		_vote_board.ready_line(_k("start_round"), game.lobby.is_ready(me.peer_id), game.lobby.count())
	_vote_panel.visible = _vote.visible
	if phase == PH.Phase.LOBBY and not _results.is_empty() and not Net.args.has("hold-results"):
		set_match_results({})
	_results_root.visible = ((phase == PH.Phase.MATCH_OVER and moments.show_awards() and not (fighting and fight.showing_end())) or Net.args.has("hold-results")) \
		and not _results.is_empty() and not show_board
	# Server award cards: shown during ROUND_OVER (next to the recap/vote), cleared in the lobby.
	_awards_root.visible = phase == PH.Phase.ROUND_OVER and _awards_cards.get_child_count() > 0 and not show_board \
		and moments.show_awards()
	if phase == PH.Phase.LOBBY and _awards_text != "-":
		_awards.clear()
		_awards_text = "-"
		for c in _awards_cards.get_children():
			_awards_cards.remove_child(c)
			c.queue_free()
	_timer_warnings(phase, t, game.time_left)
	_top.label_settings.font_color = UiTheme.RED \
		if phase == PH.Phase.HUNTING and game.time_left <= 10.0 and game.time_left > 0.0 else UiTheme.INK
	_sub.text = _help(me, phase)
	_fold_keys(me, phase, _delta)
	_info.text = _status(me, phase)
	_update_status_panel(me, phase)
	_update_ammo_panel(me.eyes_of() if me.eyes_of() != null else me, phase)
	_lobby.visible = phase == PH.Phase.LOBBY and not show_board
	_strip.visible = not show_board and (phase == PH.Phase.LOBBY or _results_root.visible)
	if _strip.visible:
		_strip.update(loose, phase == PH.Phase.MATCH_OVER)
	if fighting:
		_status_panel.visible = false
		_ammo_panel.visible = false
		_sub.text = ""
		_top_panel.visible = phase == PH.Phase.MATCH_OVER and not fight.showing_end()
	_notice.visible = phase != PH.Phase.ROUND_OVER and phase != PH.Phase.MATCH_OVER and not show_board
	var hp_frac := float(me.health) / maxf(float(me.max_health), 1.0)
	var show_battery_ok := not fighting
	_low_hp.visible = me.alive and hp_frac < PH.HUD_LOW_HEALTH \
		and (phase == PH.Phase.HIDING or phase == PH.Phase.HUNTING)
	if _low_hp.visible:
		var pulse := 0.8 + 0.2 * sin(Time.get_ticks_msec() / 1000.0 * 5.0)
		(_low_hp.material as ShaderMaterial).set_shader_parameter("strength",
			clampf(1.0 - hp_frac / PH.HUD_LOW_HEALTH, 0.25, 1.0) * pulse)
	var show_battery: bool = show_battery_ok and game.night and me.team == PH.Team.HUNTER and me.alive \
		and phase == PH.Phase.HUNTING # (the light is off in the box and its battery full)
	_battery_box.visible = show_battery
	_battery_label.visible = show_battery
	if show_battery:
		var charge := clampf(me.battery, 0.0, 1.0)
		_battery_fill.size = Vector2((_battery_box.size.x - 6.0) * charge, 14.0)
		_battery_fill.color = Color(1.0, 0.32, 0.24) if charge <= 0.25 else Color(1.0, 0.85, 0.3)
		_battery_label.text = "FLASHLIGHT %s  %d%%" % ["ON" if me.flashlight_on else "OFF",
			roundi(charge * 100.0)]
	_blind.visible = me.team == PH.Team.HUNTER and phase == PH.Phase.HIDING and not fighting
	if _blind.visible and not visible and _blind_logged_round != game.round_num:
		_blind_logged_round = game.round_num
		print("[PH] %s: blindfold stays up with the HUD hidden" % Net.local_name)
	var eyes: Node = me.eyes_of() # out, and looking through the sniper's
	var seen: Node = eyes if eyes != null else me
	_scope.visible = seen.alive and (seen.armed or fighting) and seen.scoped_in(me.camera.fov) and not me.piloting
	_cross.player = seen
	_cross.wide = me.watch.spread() if eyes != null else -1.0
	_cross.on = seen.alive and (me.team == PH.Team.HUNTER or seen.armed) and not _blind.visible and not _scope.visible \
		and (me.ads_amount() < 0.5 or (Arsenal.pellets(me.weapon) > 1 and not me.armed)) and not game.duel.holding()
	if fighting:
		_cross.on = _cross.on and phase == PH.Phase.HUNTING and (not Arsenal.scoped(me.weapon) or me.ads_amount() < 0.05)
	_cross.ghost = not me.alive and me.free_cam and eyes == null and game.mischief.is_ghost(me)
	_picks.player = me
	_picks.on = me.alive and me.is_prop_now() and not show_board and not me.taunt_wheel_open
	_dmg_view.visible = not _dmg_marks.is_empty() and me.alive
	if _dmg_view.visible:
		_dmg_view.queue_redraw()
	_update_watched(me, phase)
	var dying: bool = me.kill_cam_active() and (phase == PH.Phase.HIDING or phase == PH.Phase.HUNTING)
	if Net.args.has("hold-death"): # screenshot hook
		dying = true
		_cards.set_found("Hunter", "AK-47")
	elif fighting:
		dying = false
	elif dying:
		_cards.set_found(me.kill_cam_killer_name(), me.kill_cam_weapon(), me.sniped_from())
	if dying:
		_center.text = ""
		_recap.text = ""
		_new_hint.visible = false
	fight.update(_delta, me, show_board or _results_root.visible)
	_cards.visible = true
	_level_card.update(_delta, game.phase == PH.Phase.LOBBY or (moments.running() and moments.show_vote()) or (game.phase == PH.Phase.MATCH_OVER and _results_root.visible))
	var staged := _cards.update(_delta, dying, show_board, result)
	_cross.visible = not staged
	if staged: # the moment has the screen to itself: the everyday panels wait
		_intro_left = 0.0
		_intro.visible = false
		_notice.visible = false
		_status_panel.visible = false
		_cross.on = false
		_cross.ghost = false
		_picks.on = false
		_scope.visible = false
		_battery_box.visible = false
		_battery_label.visible = false
		_top_panel.visible = not dying and moments.show_vote()
	_feed.visible = not (moments.running() or _cards.stand_up())
	_watching.update(_delta, me, not me.alive and not staged and not show_board and (not fighting or (fight._dead_t > game.fight.cam_time(me) and not game.fight.comes_back())) and (phase == PH.Phase.HIDING or phase == PH.Phase.HUNTING))
	_duel.update(_delta, me, _top_panel.position.y + _top_panel.size.y, staged or show_board or _cards.stand_up() and me.team != PH.Team.HUNTER and not me.armed)
	_fuse.update(_delta, me, staged or show_board or _cards.stand_up())
	_care.modulate.a = move_toward(_care.modulate.a, 1.0 if me.careful and not show_board else 0.0, _delta * 7.0)
	_care.visible = _care.modulate.a > 0.0
	if me.careful:
		_care_text.text = "Mouse wheel: turn a step" + ("  ·  %s: turn with the view again" % _k("lock_rotation") if me.rotation_locked and not me.freezing else "")
	_place_texts(phase == PH.Phase.LOBBY)
	_recap_panel.visible = not _recap.text.is_empty()
	if _blind.visible:
		var left := 0
		for p in game.all_players():
			if p.alive and p.team == PH.Team.PROP:
				left += 1
		var tip_i := posmod(game.round_num * 3 + int(game.time_left / 5.0), BLIND_TIPS.size())
		_blind_board.update(game.map_id, game.night, game.round_num, maxf(game.time_left, 0.0), float(game.hide_time), left, _wait_tip(tip_i))
		_kit_board.update(me.kit)
		_status_panel.visible = false # the tools lie here; nothing to see in them yet
		_ammo_panel.visible = false
	_slap_edges()


## Where the words go: messages, chat, what the loudspeaker says, short notices. Usually the messages hang under the top
## bar and the rest has its place round the middle. The hunters' waiting board fills the whole screen, so while it is up
## they share the strip under its tools: chat on the left, loudspeaker and notices in the middle, messages on the right,
## each the newest lines that fit.
func _place_texts(lobby: bool) -> void:
	var low := _blind.visible
	if low != _texts_low:
		_texts_low = low
		for c: Control in [_feed, _notice]:
			c.anchor_top = 1.0 if low else 0.0
			c.anchor_bottom = 1.0 if low or c == _notice else 0.0
			c.grow_vertical = Control.GROW_DIRECTION_BEGIN if low else Control.GROW_DIRECTION_END
		for c: Control in [_notice, _caption]:
			c.anchor_left = 0.5 if low or c == _caption else 0.0
			c.anchor_right = 0.5 if low or c == _caption else 1.0
			c.offset_left = -TEXT_MID if low else (-330.0 if c == _caption else 0.0)
			c.offset_right = TEXT_MID if low else (330.0 if c == _caption else 0.0)
		_notice.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM if low else VERTICAL_ALIGNMENT_CENTER
		_notice.offset_bottom = 0.0
	var half := _blind.size.x * 0.5
	var room := _blind.size.y - _kit_board.position.y - _kit_board.get_combined_minimum_size().y - 14.0 if low else INF
	# messages
	var at := -5.0
	if not low:
		at = 104.0 if game.gunning() and game.phase != PH.Phase.MATCH_OVER and fight.feed_height() < 70.0 else 34.0 + fight.feed_height() if game.gunning() and game.phase != PH.Phase.MATCH_OVER else 104.0 if not _level_card.visible else maxf(104.0, _level_card.offset_top + _level_card.size.y + 12.0) # same corner
	_feed.offset_top = at
	_feed.offset_bottom = at
	for l: RichTextLabel in _feed.get_children():
		var wrap := low and (l.autowrap_mode != TextServer.AUTOWRAP_OFF or l.get_combined_minimum_size().x > half - TEXT_MID - 40.0)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if wrap else TextServer.AUTOWRAP_OFF
		l.custom_minimum_size.x = half - TEXT_MID - 40.0 if wrap else 0.0
	_newest_only(_feed, room if not (low and _ballot.visible) else -1.0, 4.0)
	# chat
	_chat_edit.offset_bottom = -10.0 if low else -150.0 if lobby else -90.0 # (the lobby's tape is down there)
	if not low and not lobby and game.gunning() and game.fight.mode == PH.Mode.ZOMBIES:
		_chat_edit.offset_bottom = -HordeHud.corner(game.fight.horde, game) # (points, and how the others are)
	_chat_edit.offset_top = _chat_edit.offset_bottom - 34.0
	var chat_room := room - (40.0 if chat_open else 0.0) if low else 250.0
	_chat_box.offset_bottom = -10.0 if low and not chat_open else _chat_edit.offset_top - 6.0
	if lobby: # (a full lobby's list reaches far down)
		chat_room = minf(chat_room, _blind.size.y + _chat_box.offset_bottom - _lobby.position.y - _lobby.size.y - 10.0)
	_chat_box.offset_top = _chat_box.offset_bottom - chat_room
	_chat_box.offset_right = half - TEXT_MID - 16.0 if low else 560.0
	_chat_edit.offset_right = _chat_box.offset_right
	_newest_only(_chat_box, chat_room, 4.0)
	# the loudspeaker, and notices over it
	_caption.offset_bottom = -10.0 if low else (-30.0 if not _watching.visible else -34.0 - _watching.size.y)
	if xp_bar != null and xp_bar.visible: # (over the experience bar, not on it)
		_caption.offset_bottom = minf(_caption.offset_bottom, -76.0)
	_caption.offset_top = _caption.offset_bottom - _caption.get_combined_minimum_size().y
	# a prop's own lines, from the bottom up: the fuse, careful mode, the first-time tips
	var up := _blind.size.y - 96.0
	_fuse.position = Vector2((_blind.size.x - FuseStrip.WIDTH) * 0.5, up - FuseStrip.TALL)
	if _fuse.visible:
		up -= FuseStrip.TALL + 4.0
	if _care.visible:
		_care.size = _care.get_combined_minimum_size()
		_care.position = Vector2((_blind.size.x - _care.size.x) * 0.5, up - _care.size.y)
		up -= _care.size.y + 8.0
	_tips.lift = maxf(_blind.size.y - 150.0 - up, 0.0)
	var chooser: Node = game.local_player()
	if chooser != null and game.fight != null and game.fight.choosing(chooser) and (game.phase == PH.Phase.HIDING or not chooser.alive):
		_tips.lift = maxf(_tips.lift, 236.0) # (over the gun or class cards, not on them)
	if low: # (always above the two lines the loudspeaker may need, so it does not jump)
		_notice.offset_bottom = minf(-76.0, _caption.offset_top - 4.0)
		_notice.offset_top = _notice.offset_bottom - _notice.get_combined_minimum_size().y
	elif game.last_stand_id != 0 and game.phase == PH.Phase.HUNTING and not game.duel.holding(): # a duel: nothing is written where one aims
		_notice.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
		_notice.offset_top = 0.0
		_notice.offset_bottom = -_tips.taken() if _tips.taken() > 0.0 else -150.0
		if _caption.modulate.a > 0.0:
			_notice.offset_bottom = minf(_notice.offset_bottom, _caption.offset_top - 6.0)
	else:
		_notice.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_notice.offset_top = 140.0
		_notice.offset_bottom = 0.0
	# the lobby's list, under the top bar when it is too wide to stand next to it; the message of the day goes next to it
	var wide := _lobby.position.x + _lobby.size.x > _top_panel.position.x - 12.0
	_lobby.position.y = 24.0 if not wide else _top_panel.position.y + _top_panel.size.y + 14.0
	var side := maxf(220.0, _lobby.position.x + _lobby.size.x + 20.0)
	_motd.offset_left = side
	_motd.offset_right = -side if not wide else -220.0
	# who talks: in the corner next to the clock while the waiting board or the cards of the end fill the left side
	var corner := low or _awards_root.visible or _results_root.visible
	_voices.top = 8.0 if corner else maxf(_lobby.position.y + _lobby.size.y + 12.0, _voices.size.y * 0.42) if lobby else -1.0
	if _voices.top < 0.0 and _job_card != null and _job_card.bottom() > _voices.size.y * 0.42 - 8.0:
		_voices.top = _job_card.bottom() + 12.0
	_voices.most = 3 if low else 5 if corner else 7
	# the vote to kick somebody
	_ballot.place(low, _lobby.position.x + _lobby.size.x + 16.0 if lobby else 22.0)


## Shows the last children of `box` that fit into `room`, the newest in any case (unless there is no room at all).
func _newest_only(box: VBoxContainer, room: float, gap: float) -> void:
	for i in range(box.get_child_count() - 1, -1, -1):
		var line := box.get_child(i) as Control
		var h := line.get_combined_minimum_size().y
		line.visible = h <= room or (room > 0.0 and i == box.get_child_count() - 1)
		room -= h + gap


## Cards that just appeared slap onto the table (with a cardboard swish); award cards one by one.
func _slap_edges() -> void:
	var watch := [_board_root.get_child(0), _recap_panel, _vote_panel, _awards_root]
	if _results_root != null:
		watch.append(_results_card)
	for c: Control in watch:
		var shown := c.is_visible_in_tree()
		if shown and not _shown_last.get(c, false):
			if c == _results_card and _results_mvp != null:
				UiTheme.slap_in(c)
				UiTheme.slap_in(_results_mvp, 0.35) # the MVP card lands a beat later
				# A method (not a lambda): the connection dies with the HUD if the game is left in between.
				get_tree().create_timer(0.35).timeout.connect(_card_sound)
			elif c == _awards_root:
				var i := 0
				for card in _awards_cards.get_children():
					UiTheme.slap_in(card as Control, 0.12 * i)
					i += 1
			else:
				UiTheme.slap_in(c)
			if c != _vote_panel: # the vote swaps in for the recap mid-screen: no second swish
				Sfx.play_ui(self, "ui_card", -4.0)
		_shown_last[c] = shown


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
		Sfx.play_ui(self, "timer", -7.0)
		if fight.calls_time():
			Sfx.play_voice(self, "vo_one_minute", 0.35)
		print("[PH] %s: round timer at 60 s" % Net.local_name)
	if _timer_prev_sec > 30 and sec <= 30:
		Sfx.play_ui(self, "timer", -7.0)
		if fight.calls_time():
			Sfx.play_voice(self, "vo_thirty", 0.35)
		print("[PH] %s: round timer at 30 s" % Net.local_name)
	if sec <= 10 and not _timer_final:
		_timer_final = true
		print("[PH] %s: timer warnings - last 10 s" % Net.local_name)
	if sec <= 10 and sec < _timer_prev_sec:
		Sfx.play_ui(self, "tick", -2.0)
	_timer_prev_sec = sec


## The line of keys under the clock goes once you have had time to read it; a new role brings its own line back.
func _fold_keys(me: Node, phase: int, delta: float) -> void:
	var play: bool = me.alive and (phase == PH.Phase.HIDING or phase == PH.Phase.HUNTING)
	var kind := "%d %s %s %d" % [me.team, me.armed, play, phase if me.team == PH.Team.HUNTER else 0]
	if kind != _keys_for:
		_keys_for = kind
		_keys_t = 0.0
	_keys_t += delta
	var seen := 1.0
	if play and Settings.key_hints == 2:
		seen = 0.0
	elif play and Settings.key_hints == 1:
		seen = clampf(PH.KEYS_SHOWN + 1.0 - _keys_t, 0.0, 1.0)
	_sub.modulate.a = seen
	_sub.visible = seen > 0.0 and _sub.text != ""


## A tip for hunters in the box (and for who waits to join), with the keys as this player has set them.
func _wait_tip(i: int) -> String:
	return str(BLIND_TIPS[i]).format({"scanner": _k("scanner"), "lock_rotation": _k("lock_rotation"), "grenade": _k("grenade")})


func _help(me: Node, phase: int) -> String:
	if phase != PH.Phase.ROUND_OVER and phase != PH.Phase.MATCH_OVER and phase != PH.Phase.LOBBY \
			and not me.alive and me.kill_cam_active():
		return "KILL CAM - killed by %s  (%.1fs)" % [me.kill_cam_killer_name(), me.kill_cam_time_left()]
	if phase == PH.Phase.MATCH_OVER:
		return "Match over - final results. Scores reset when the next match starts."
	if phase == PH.Phase.LOBBY:
		return "WASD move  ·  %s jump  ·  %s sprint  ·  %s scores  ·  %s chat  ·  hold %s to talk  ·  Esc menu" % [
			_k("jump"), _k("sprint"), _k("scoreboard"), _k("chat"), _k("voice")]
	if phase == PH.Phase.ROUND_OVER:
		return "Back to the lobby in a moment  ·  %s: vote for the next map  ·  %s: ready" % [_vote_keys(), _k("start_round")] \
			if MapBuilder.count() > 1 else "Back to the lobby in a moment  ·  %s: ready" % _k("start_round")
	if not me.alive:
		if me.team == PH.Team.NONE:
			return "Spectating - you join the next round  ·  %s / %s: watch players  ·  %s camera" % [
				_k("shoot"), _k("spectate_prev"), _k("free_cam")]
		var target: Node = me.spectate_target()
		if me.eyes_of() != null or (me.watch != null and me.watch.comes_back and me.restricted_view()):
			return "" # (the tag at the bottom says it all)
		if game.mischief.is_ghost(me):
			return "You are a ghost: %s flicker the lamps  ·  %s rattle what you look at  ·  %s / %s watch players  ·  %s camera" % [
				_k("grenade"), _k("use"), _k("shoot"), _k("spectate_prev"), _k("free_cam")]
		if target and me.restricted_view(): # out hunters only watch their team (no free camera)
			return "Watching %s (hunter)  ·  %s / %s: next / previous hunter" % [
				target.display_name, _k("shoot"), _k("spectate_prev")]
		if me.restricted_view():
			return "You're out - nobody else to watch"
		if target:
			return "Watching %s (%s)  ·  %s / %s: next / previous  ·  %s camera" % [
				target.display_name, PH.team_name(target.team), _k("shoot"), _k("spectate_prev"), Net.key_text("free_cam")]
		return "Free cam %d m/s  ·  WASD/Space/Ctrl fly  ·  Shift fast  ·  %s follow cam" % [
			roundi(me.free_cam_speed()), Net.key_text("free_cam")]
	if me.team == PH.Team.HUNTER and game.phase == PH.Phase.HIDING:
		return "%s to %s pick your tool  ·  %s talk  ·  Esc menu" % [_k("weapon_1"), _k("weapon_4"), _k("voice")]
	if me.team == PH.Team.HUNTER:
		var tool := "  ·  %s %s" % [_k("clone"), "whistle" if me.kit == HunterKit.WHISTLE else "sensor"] if HunterKit.uses(me.kit) > 0 else ""
		return "%s shoot  ·  %s aim  ·  %s/%s weapon  ·  %s reload  ·  %s scanner  ·  %s grenade%s  ·  %s crouch  ·  %s talk%s  ·  Esc menu" % [
			_k("shoot"), _k("spectate_prev"), _k("weapon_1"), _k("weapon_2"), _k("lock_rotation"), _k("scanner"), _k("grenade"), tool, _k("crouch"), _k("voice"),
			("  ·  %s flashlight" % _k("flashlight")) if game.night else ""]
	if me.armed:
		return "LAST STAND  ·  %s shoot  ·  %s zoom  ·  %s steady aim  ·  %s crouch  ·  Esc menu" % [
			_k("shoot"), _k("spectate_prev"), _k("sprint"), _k("crouch")]
	if me.team == PH.Team.PROP:
		return "%s disguise  ·  %s decoy clone  ·  %s lock facing  ·  hold %s taunt (+1 to +3)  ·  %s throw your voice  ·  %s talk  ·  %s freeze  ·  hold %s careful  ·  %s unstuck  ·  Esc menu" % [
			_k("use"), _k("clone"), _k("lock_rotation"), _k("taunt"), _k("throw_voice"), _k("voice"), _k("freeze"), _k("spectate_prev"), _k("unstuck")]
	return ""


func _ready_in(kind: String) -> String:
	var t: float = game.mischief.wait_left(kind)
	return "in %d s" % ceili(t) if t > 0.0 else "ready (%s)" % _k("grenade" if kind == Mischief.LAMP else "use")


func _status(me: Node, phase: int) -> String:
	if phase == PH.Phase.LOBBY:
		return "%s\nRoom: %s" % [Net.player_name(me.peer_id), me.room_name]
	if not me.alive:
		var mode := "Spectating"
		if not me.restricted_view() and (me.free_cam or me.spectate_target() == null):
			mode = "Free cam - %d m/s (Shift: fast)" % roundi(me.free_cam_speed())
		var out := "Room: %s\n%s" % [me.room_name, mode]
		if game.mischief.is_ghost(me):
			out += "\nGhost: lamps %s  ·  rattle %s" % [_ready_in(Mischief.LAMP), _ready_in(Mischief.RATTLE)]
		return out
	var s := "Room: %s" % me.room_name
	if me.stamina < PH.STAMINA_MAX - 0.01 and not me.armed: # props sprint on stamina too (1.14.0)
		s += "\nStamina %d%%%s" % [roundi(me.stamina / PH.STAMINA_MAX * 100.0),
			"  (recovering)" if me.stamina <= 0.0 else ""]
	if me.team == PH.Team.HUNTER:
		if me.crouching:
			s += "\nCrouching - smaller and quieter"
	if me.team == PH.Team.PROP and not me.armed:
		s += "\nDisguise: %s%s  ·  Clone %s (%s)" % [PropLibrary.prop_name(me.current_form()),
			"  (locked)" if me.rotation_locked else "", "ready" if me.clones_left > 0 else "used", _k("clone")]
		var wait: float = game.mischief.wait_left(Mischief.VOICE) if me.throws_left > 0 else 0.0
		s += "\nThrow your voice: %s (%s)%s" % ["●".repeat(me.throws_left) + "○".repeat(maxi(int(game.rule("throws")) - me.throws_left, 0)),
			_k("throw_voice"), "  in %d s" % ceili(wait) if wait > 0.0 else ""]
		if me.freezing:
			s += "\nFROZEN - cannot move, jump or turn (%s %s)" % [Net.key_text("freeze"), "to unfreeze" if Settings.freeze_toggle else "held"]
		if me.speed_burst_left() > 0.0:
			s += "\nAdrenaline! %.1fs" % me.speed_burst_left()
	return s


## Header line + health bar of the bottom-left panel.
func _update_status_panel(me: Node, phase: int) -> void:
	var team_color := UiTheme.RED if me.team == PH.Team.HUNTER else UiTheme.GREEN
	if me.team == PH.Team.NONE:
		team_color = UiTheme.INK_SOFT
	if phase == PH.Phase.LOBBY:
		_status_head.text = Net.player_name(me.peer_id)
		_status_head.label_settings.font_color = UiTheme.INK
		_info.text = "Room: %s" % me.room_name
		_hp_row.visible = false
		return
	var team_text := PH.team_name(me.team).to_upper() if me.team != PH.Team.NONE else "SPECTATOR"
	if me.armed:
		team_text = "LAST STAND"
		team_color = UiTheme.RED
	_status_head.text = "%s  ·  %d pt%s%s" % [team_text, me.score, "" if me.score == 1 else "s",
		"" if me.alive else "  ·  OUT"]
	_status_head.label_settings.font_color = team_color
	_hp_row.visible = me.alive and me.team != PH.Team.NONE
	if _hp_row.visible:
		var frac := clampf(float(me.health) / maxf(float(me.max_health), 1.0), 0.0, 1.0)
		_hp_fill.size = Vector2(PH.HUD_HEALTH_BAR_WIDTH * frac, 14)
		_hp_fill.color = UiTheme.GREEN.lerp(UiTheme.ORANGE, clampf((0.7 - frac) / 0.35, 0.0, 1.0)) \
			if frac > PH.HUD_LOW_HEALTH else UiTheme.RED
		_hp_text.text = "%d / %d" % [me.health, me.max_health]


## Weapon, ammo and gadgets (bottom right) for living hunters and the armed Last Stand prop.
func _update_ammo_panel(me: Node, phase: int) -> void:
	var active := phase == PH.Phase.HIDING or phase == PH.Phase.HUNTING
	_ammo_panel.visible = active and me.alive and (me.team == PH.Team.HUNTER or me.armed) and not game.gunning() # (the modes with guns draw their own)
	if not _ammo_panel.visible:
		return
	if me.armed:
		_ammo_big.text = str(me.rounds_left())
		_ammo_max.text = "/ %d" % game.duel.rounds
		_ammo_big.label_settings.font_color = UiTheme.RED if me.ammo <= 0 else UiTheme.INK
		_ammo_name.text = "SNIPER RIFLE" + ("  ·  EMPTY" if me.ammo <= 0 else "")
		_ammo_extra.text = "" if me != game.local_player() else "Steady aim %.1f s (hold %s while scoped)" % [me.steady_time_left(), _k("sprint")]
		return
	var pips := func(n: int, total: int) -> String:
		return "●".repeat(maxi(n, 0)) + "○".repeat(maxi(total - n, 0))
	_ammo_extra.text = "Scanner %s (%s)   Grenade %s (%s)" % [pips.call(me.scanner_uses, int(game.rule("scanner"))),
		_k("scanner"), pips.call(me.grenades_left, int(game.rule("grenades")) + (1 if me.kit == HunterKit.GRENADE else 0)), _k("grenade")]
	if HunterKit.uses(me.kit) > 0:
		_ammo_extra.text += "\n%s %s (%s)" % [HunterKit.NAMES[me.kit], pips.call(me.kit_uses, HunterKit.uses(me.kit)), _k("clone")]
		if me.kit == HunterKit.WHISTLE and me.kit_uses > 0 and game.kit.whistle_wait() > 0.0 and me == game.local_player():
			_ammo_extra.text += "  again in %d s" % ceili(game.kit.whistle_wait())
	if me.weapon == 1:
		_ammo_big.text = "%d×" % PH.SHOTGUN_PELLETS
		_ammo_max.text = "pellets"
		_ammo_big.label_settings.font_color = UiTheme.INK
		_ammo_name.text = "SHOTGUN"
		return
	var rounds: int = me.rounds_left()
	_ammo_big.text = str(rounds)
	_ammo_max.text = "/ %d" % PH.AK_MAG
	var low: bool = rounds <= PH.AK_MAG / 5
	_ammo_big.label_settings.font_color = UiTheme.RED if low else UiTheme.INK
	if me.reloading:
		_ammo_name.text = "AK-47  ·  RELOADING..."
	elif me.ak_ammo <= 0:
		_ammo_name.text = "AK-47  ·  %s TO RELOAD" % _k("lock_rotation")
	else:
		_ammo_name.text = "AK-47"


## The vote keys for help lines: "1-6" on default keys, else each key listed.
func _vote_keys() -> String:
	var n := mini(6, MapBuilder.count())
	var keys := PackedStringArray()
	var plain := true
	for i in n:
		keys.append(_k("weapon_%d" % (i + 1)))
		plain = plain and keys[i] == str(i + 1)
	return ("1-%d" % n) if plain else "/".join(keys)


## The key currently bound to an input action, for help lines.
func _k(action: String) -> String:
	return Net.key_text(action)


## Ping for one peer: local, the server (from a client) or another client (server only).
func _ping_text(id: int) -> String:
	if id == 1 or (id == multiplayer.get_unique_id() and multiplayer.is_server()):
		return "host"
	if Net.pings.has(id): # the server's table: every client's link to the host
		return "%dms" % int(Net.pings[id])
	var mp := multiplayer.multiplayer_peer
	if mp is NetPeer and not multiplayer.is_server():
		if id == multiplayer.get_unique_id(): # my own link, before the first table arrives
			return "%dms" % (mp as NetPeer).ping(1)
	return "-"
