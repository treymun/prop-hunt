class_name MapPhotos
## Photos of the maps, five each (assets/maps/map<id>_<n>.jpg, 960x540; the first is the one on the
## loading card, the map vote and the hosting menu). They were taken in the game on High by day. To take
## new ones: `--host --map=N --hide-hud --graphics=high --tour=DIR --tour-shots=3` photographs every room
## (map_tour.gd); pick, save at 960x540 and run tools/fix_texture_imports.py.

const CAPTIONS := [
	["Main hall", "Rec room", "Storage room", "Break room", "Locker room"],
	["Reception", "Games room", "Lounge", "Break room", "Wellness room"],
	["Patio", "Living room", "Kids' bedroom", "Teen bedroom", "Home cinema"],
	["Produce", "Entrance", "Bakery & deli", "Customer service", "Service alley"],
	["Playground", "Duck pond", "Park entrance", "Garden beds", "Sports court"],
	["Classroom", "Gym", "Cafeteria", "Library", "Entrance lobby"],
]


static func count(map_id: int) -> int:
	return CAPTIONS[map_id].size() if map_id >= 0 and map_id < CAPTIONS.size() else 0


static func photo(map_id: int, i := 0) -> Texture2D:
	if DisplayServer.get_name() == "headless" or i < 0 or i >= count(map_id):
		return null
	return load("res://assets/maps/map%d_%d.jpg" % [map_id, i]) as Texture2D


static func caption(map_id: int, i := 0) -> String:
	return CAPTIONS[map_id][i] if i >= 0 and i < count(map_id) else ""


static func picture(size: Vector2) -> TextureRect:
	var t := TextureRect.new()
	t.custom_minimum_size = size
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	t.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t


## A photo print: white border, the caption in marker pen underneath. Its "photo" and "caption" metas
## hold the two nodes to change; `tilt` in degrees needs a plain (not container) parent.
static func snapshot(size: Vector2, tilt := 0.0, font := 24) -> PanelContainer:
	var card := PanelContainer.new()
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.985, 0.975, 0.95)
	st.set_content_margin_all(12)
	st.content_margin_bottom = 6
	st.shadow_color = Color(0, 0, 0, 0.45)
	st.shadow_size = 7
	st.shadow_offset = Vector2(4, 6)
	card.add_theme_stylebox_override("panel", st)
	card.rotation = deg_to_rad(tilt)
	card.set_meta("rest_rotation", card.rotation)
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_theme_constant_override("separation", 3)
	card.add_child(col)
	var pic := picture(size)
	col.add_child(pic)
	var cap := Label.new()
	cap.label_settings = UiTheme.marker_settings(font, UiTheme.INK)
	cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(cap)
	card.set_meta("photo", pic)
	card.set_meta("caption", cap)
	return card


static func fill(card: Control, map_id: int, i := 0, text := "") -> void:
	(card.get_meta("photo") as TextureRect).texture = photo(map_id, i)
	(card.get_meta("caption") as Label).text = text if text != "" else caption(map_id, i)
