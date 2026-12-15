extends SceneTree
## Pictures of the experience screens without playing (1.31.0): the XP bar with "+XP" rising from it, the card after a round,
## the level-up in the middle of the screen, and every rank's badge.
##   godot --path . --resolution 1600x900 --position 4000,4000 -s tools/ui_preview.gd -- --out=C:/dir [--back=picture.jpg] [--xp]
## (--xp lets Progress count this window as a player's.) Writes xp_bar.png, level_*.png and badges.png;
## with --locker also locker_0.png and locker_1.png (the Locker page, top and bottom: hats, paints, the custom classes).

class FakeFight:
	extends RefCounted
	var mode := PH.Mode.TDM
	var horde: Node = null


class FakeMe:
	extends Node
	var score := 0
	var finds := 0
	var taunts := 0


class FakeGame:
	extends Node
	var phase := PH.Phase.HUNTING
	var fight := FakeFight.new()
	var me := FakeMe.new()

	func local_player() -> Node:
		return me

	func gunning() -> bool:
		return true


var _out := ""
var _root: Control
var _layer: CanvasLayer


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			_out = a.substr(6)
	DirAccess.make_dir_recursive_absolute(_out)
	_go.call_deferred()


func _shot(name_: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(_out + "/" + name_ + ".png")
	print("[PH] ui_preview: ", name_)


func _wait(s: float) -> void:
	var until := Time.get_ticks_msec() + int(s * 1000.0)
	while Time.get_ticks_msec() < until:
		await process_frame


func _go() -> void:
	await process_frame
	_layer = CanvasLayer.new()
	root.add_child(_layer)
	_root = Control.new()
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_layer.add_child(_root)
	var back := TextureRect.new()
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	back.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	back.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--back="):
			var img := Image.load_from_file(a.substr(7))
			if img != null:
				back.texture = ImageTexture.create_from_image(img)
	if back.texture == null:
		var g := Gradient.new()
		g.colors = PackedColorArray([Color(0.35, 0.42, 0.5), Color(0.62, 0.58, 0.5)])
		var gt := GradientTexture2D.new()
		gt.gradient = g
		gt.fill_to = Vector2(0, 1)
		back.texture = gt
	_root.add_child(back)
	# the bar while playing: a kill, then another, then an assist
	Progress.xp = Progress.at(0)[1] + 1700
	var game := FakeGame.new()
	root.add_child(game)
	var bar := XpBar.new()
	bar.game = game
	_root.add_child(bar)
	await _wait(0.4)
	game.me.finds = 1
	await _wait(0.25)
	game.me.finds = 2
	await _wait(0.35)
	await _shot("xp_bar")
	# the card after the round, passing a level, and the level-up in the middle
	game.phase = PH.Phase.ROUND_OVER
	var card := LevelCard.new()
	_root.add_child(card)
	card.on_level = bar.level_up
	var lv := 9 # to 10: a new rank
	var from := 0
	for l in range(1, lv):
		from += Progress.cost(l)
	from += Progress.cost(lv) - 120
	Progress.xp = from + 640
	card.earned(from, from + 640)
	var t := 0.0
	var marks := {0.5: "level_0", 1.9: "level_1", 2.6: "level_2", 4.2: "level_3"}
	while t < 4.4:
		card.update(1.0 / 60.0, true)
		await process_frame
		t += 1.0 / 60.0
		for m: float in marks:
			if absf(t - m) < 0.5 / 60.0:
				await _shot(str(marks[m]))
	bar.queue_free()
	card.queue_free()
	# every rank's badge, and a few levels in between
	var sheet := Control.new()
	sheet.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.add_child(sheet)
	var levels := [1, 4, 9, 10, 15, 19, 20, 25, 29, 30, 35, 39, 40, 45, 49, 50]
	sheet.draw.connect(func() -> void:
		sheet.draw_rect(Rect2(Vector2.ZERO, sheet.size), Color(0.08, 0.08, 0.1))
		for i in levels.size():
			var at := Vector2(80 + (i % 8) * 185, 150 + (i / 8) * 330)
			LevelBadge.draw(sheet, Rect2(at, Vector2(150, 150)), levels[i], 0.6)
			sheet.draw_string(UiTheme.marker(), at + Vector2(0, 190), "%d %s" % [levels[i], Progress.rank_name(levels[i])], HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color.WHITE))
	sheet.queue_redraw()
	await _wait(0.2)
	await _shot("badges")
	if "--locker" in OS.get_cmdline_user_args():
		sheet.queue_free()
		var panel := PanelContainer.new()
		panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		panel.theme = UiTheme.build()
		panel.add_theme_stylebox_override("panel", UiTheme.card("paper", false, 26, 22))
		_root.add_child(panel)
		var scroll := ScrollContainer.new()
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		panel.add_child(scroll)
		var page: Control = load("res://scripts/locker.gd").new() # (loaded now: it needs the Net autoload, which -s scripts compile before)
		scroll.add_child(page)
		await _wait(1.2)
		await _shot("locker_0")
		scroll.scroll_vertical = 100000
		await _wait(0.5)
		await _shot("locker_1")
	quit()
