extends Control
## Who is talking (1.24.0): a strip per voice on the left edge, ours with a live level. Part of the HUD.

const ROW := 34.0

var game: Node
var top := -1.0 # where the strips begin (the HUD says so when other things are in the way), -1 = the usual place
var most := 7
var _rows: Array = [] # [text, level, our own?]


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(_delta: float) -> void:
	var v: VoiceChat = game.voice
	var rows: Array = []
	var listed: bool = game.phase == PH.Phase.LOBBY # (there the list of players shows it)
	if v.talking:
		if not listed:
			rows.append(["You", v.level, true])
	elif v.mic_trouble != "" and Input.is_action_pressed("voice"):
		rows.append([v.mic_trouble, 0.0, true])
	if Net.args.has("hold-voices"): # screenshots
		rows = [["You", 0.55, true], ["Lampy", 0.8, false], ["Old Chair", 0.25, false]]
	for h: Array in v.heard_now() if not listed else []:
		rows.append([h[0], h[1], false])
	if rows.is_empty() and _rows.is_empty():
		return
	_rows = rows
	queue_redraw()


## Who is talking right now and how loud, for the list of players in the lobby.
func by_name() -> Dictionary:
	var out := {}
	var v: VoiceChat = game.voice
	if v.talking:
		out["You"] = maxf(v.level, 0.05)
	for h: Array in v.heard_now():
		out[h[0]] = maxf(float(h[1]), 0.05)
	return out


func _draw() -> void:
	var font := UiTheme.body()
	var from := size.y * 0.42 if top < 0.0 else top
	for i in mini(_rows.size(), most):
		var r: Array = _rows[i]
		var text := str(r[0])
		var wide := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x + 62.0
		var at := Vector2(0, from + i * ROW)
		var ink: Color = UiTheme.RED if r[2] else UiTheme.INK
		draw_rect(Rect2(at + Vector2(2, 3), Vector2(wide, ROW - 6)), Color(0, 0, 0, 0.28))
		draw_rect(Rect2(at, Vector2(wide, ROW - 6)), Color(0.985, 0.965, 0.91, 0.95))
		draw_rect(Rect2(at, Vector2(5, ROW - 6)), ink)
		_speaker(at + Vector2(16, (ROW - 6) * 0.5), ink, float(r[1]))
		draw_string(font, at + Vector2(50, 20), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 19, UiTheme.INK)


## A little loudspeaker with up to three waves.
func _speaker(c: Vector2, ink: Color, loud: float) -> void:
	draw_colored_polygon(PackedVector2Array([c + Vector2(-4, -3), c + Vector2(0, -3), c + Vector2(6, -8),
		c + Vector2(6, 8), c + Vector2(0, 3), c + Vector2(-4, 3)]), ink)
	for k in 3:
		var on := loud > 0.08 + k * 0.24
		draw_arc(c + Vector2(6, 0), 5.0 + k * 4.5, -0.75, 0.75, 10, Color(ink, 0.95 if on else 0.16), 2.0, true)
