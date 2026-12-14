class_name WatchTag
extends PanelContainer
## Bottom middle while you are out (1.29.0): whom you watch and how, how they are doing, and the keys for another view.

const KEYS_SHOWN := 9.0 # s the keys stay after the view changed

var game: Node
var _name: Label
var _how: Label
var _health: Control
var _keys: Label
var _share := 1.0
var _for := ""
var _since := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_stylebox_override("panel", UiTheme.tape_box(22, 5))
	visible = false
	MomentCards._place(self, 0.5, 1.0, -26.0)
	grow_vertical = Control.GROW_DIRECTION_BEGIN
	var col := MomentCards._column(self, 1)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 10)
	col.add_child(row)
	_how = UiTheme.dymo_label("", 17, UiTheme.DYMO)
	_how.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_how)
	_name = MomentCards._marker(row, 24, UiTheme.INK)
	_health = Control.new()
	_health.custom_minimum_size = Vector2(200, 5)
	_health.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_health.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_health.draw.connect(_draw_health)
	col.add_child(_health)
	_keys = MomentCards._body(col, 16, UiTheme.INK_SOFT)


## Every frame, from the Hud.
func update(delta: float, me: Node, on: bool) -> void:
	visible = on
	if not on:
		_for = ""
		return
	var eyes: Node = me.eyes_of()
	var to: Node = eyes if eyes != null else me.spectate_target()
	var key := Net.key_text("free_cam")
	var may: bool = me.watch != null and me.watch.eyes_allowed()
	var kind := "free"
	if eyes != null:
		kind = "eyes"
		_how.text = "THE SNIPER'S EYES"
		_name.text = eyes.display_name
		_keys.text = "%s: from behind" % key
	elif to != null:
		kind = "behind"
		var hunter: bool = to.team == PH.Team.HUNTER
		_how.text = "WATCHING" if not to.armed else "THE SNIPER"
		_name.text = to.display_name if hunter or to.armed or me.restricted_view() else "%s (%s)" % [to.display_name, to.form_name()]
		_keys.text = "" if me.restricted_view() else "%s: free camera" % key
	elif me.restricted_view(): # (an out hunter does not fly around: the picture stands still)
		kind = "waits"
		_how.text = "YOU'RE OUT"
		_name.text = ""
		_keys.text = ""
	else:
		_how.text = "FREE CAMERA"
		_name.text = ""
		_keys.text = "%s: %s" % [key, "the sniper's eyes" if may else "watch somebody"]
	if kind == "eyes" or kind == "behind":
		_keys.text += "%s%s / %s: somebody else" % ["    " if _keys.text != "" else "", Net.key_text("shoot"), Net.key_text("spectate_prev")]
	var back: bool = me.watch != null and me.watch.comes_back and me.restricted_view()
	if back: # one message, the one that counts
		var s := ceili((me.watch.back_ms - Time.get_ticks_msec()) / 1000.0)
		var when := "Back in %d" % s if s > 0 else "Here you go"
		if kind == "waits":
			_how.text = "LAST LIFE" if me.team == PH.Team.HUNTER else "AS A HUNTER"
			_name.text = when
		else:
			_keys.text = "%s%s" % [when, " - last life" if me.team == PH.Team.HUNTER else " - as a hunter"]
	_name.visible = _name.text != ""
	var now := "%s %d %s" % [kind, to.peer_id if to != null else 0, may]
	if now != _for:
		_for = now
		_since = 0.0
	_since += delta
	_keys.visible = _keys.text != "" and (_since < KEYS_SHOWN or kind == "free" or back)
	_health.visible = to != null and to.alive and to.team != PH.Team.NONE
	if _health.visible:
		var share := clampf(float(to.health) / maxf(float(to.max_health), 1.0), 0.0, 1.0)
		if share != _share or _since <= delta:
			_share = share
			_health.queue_redraw()
	reset_size()


func _draw_health() -> void:
	_health.draw_rect(Rect2(Vector2.ZERO, _health.size), Color(UiTheme.INK, 0.15))
	_health.draw_rect(Rect2(Vector2.ZERO, Vector2(_health.size.x * _share, _health.size.y)), UiTheme.GREEN if _share > PH.HUD_LOW_HEALTH else UiTheme.RED)
