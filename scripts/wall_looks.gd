class_name WallLooks
extends RefCounted
## What each room's walls are covered with (1.22.0): painted block, brick, tiles, boards, wallpaper or
## plain plaster. All walls of a map share one material. It looks up the room in front of each bit of wall
## in a small picture of the map, so a wall between two rooms shows each room its own side, without any
## extra geometry. Scuffs and dirt near the floor are part of it. Colours show on Low too; the patterns
## and bumps need Medium or High.

## layer number = place in this list: [texture, repeats per metre]
const LAYERS := [["plaster", 0.4], ["concrete", 0.32], ["brick", 0.96], ["block", 0.83], ["boards", 0.71],
	["metro", 1.11], ["paper_stripe", 0.83], ["paper_leaf", 1.1]]
## How bright each of them is on the whole, stains and scuffs included. Low draws no patterns: its flat walls are toned by this, or
## people would stand out against them far better than on High (1.28.0, see Materials.TONES and tools/fair_check.gd).
const TONES: Array[float] = [0.88, 0.81, 0.84, 0.88, 0.84, 0.89, 0.91, 0.91]
const ROOMY := 8 # lookup pixels per metre

const CREAM := Color(0.9, 0.87, 0.78)
const TILE := Color(0.93, 0.95, 0.94)
const TILE_BLUE := Color(0.78, 0.87, 0.9)
const TILE_GREEN := Color(0.79, 0.89, 0.83)
const BRICK := Color(0.74, 0.46, 0.36)
const BRICK_PALE := Color(0.86, 0.72, 0.6)
const OAK := Color(0.68, 0.5, 0.33)
const WALNUT := Color(0.5, 0.35, 0.24)

## map -> room name -> [layer, colour]. "*" = every room not listed (missing = the
## map's own wall colour), "outside" = wherever there is no room.
const ROOMS := {
	0: {"*": ["block", Color(0.85, 0.83, 0.76)], "Loading dock": ["brick", BRICK_PALE], "Packing bay": ["block", Color(0.74, 0.8, 0.82)],
		"Storage room": ["brick", Color(0.8, 0.62, 0.52)], "Break room": ["plaster", Color(0.93, 0.85, 0.66)], "Kitchenette": ["metro", TILE],
		"Men's toilets": ["metro", TILE_BLUE], "Women's toilets": ["metro", TILE_GREEN], "First aid room": ["metro", TILE],
		"Meeting room": ["boards", OAK], "Rec room": ["brick", BRICK], "Security office": ["plaster", Color(0.72, 0.78, 0.83)],
		"Shift office": ["plaster", Color(0.82, 0.86, 0.8)], "Drivers' room": ["plaster", Color(0.88, 0.8, 0.7)],
		"Locker room": ["metro", TILE_BLUE]},
	1: {"Reception": ["boards", Color(0.82, 0.7, 0.54)], "Director's office": ["boards", WALNUT], "Manager's office": ["paper_stripe", Color(0.8, 0.84, 0.87)],
		"Lounge": ["paper_leaf", Color(0.86, 0.88, 0.78)], "Library": ["paper_stripe", Color(0.78, 0.83, 0.76)], "Break room": ["metro", TILE],
		"Men's toilets": ["metro", TILE_BLUE], "Women's toilets": ["metro", TILE_GREEN], "Locker room": ["metro", TILE],
		"Games room": ["brick", BRICK], "Wellness room": ["paper_leaf", Color(0.8, 0.88, 0.88)], "First aid room": ["metro", TILE],
		"Meeting room": ["paper_stripe", Color(0.88, 0.88, 0.85)], "Small meeting room": ["plaster", Color(0.75, 0.82, 0.86)],
		"Training room": ["plaster", Color(0.8, 0.86, 0.8)], "Server room": ["block", Color(0.66, 0.7, 0.74)],
		"Records room": ["block", CREAM], "Archive room": ["block", CREAM], "Storage room": ["block", CREAM], "Stationery store": ["block", CREAM],
		"Bike store": ["brick", BRICK_PALE], "Mail room": ["block", Color(0.84, 0.82, 0.76)], "Cleaner's store": ["block", TILE_BLUE],
		"HR office": ["plaster", Color(0.92, 0.82, 0.72)], "Accounts office": ["plaster", Color(0.78, 0.85, 0.8)], "Interview room": ["plaster", Color(0.85, 0.8, 0.86)]},
	2: {"outside": ["brick", BRICK_PALE], "Garden": ["brick", BRICK_PALE], "East lawn": ["brick", BRICK_PALE], "Back garden": ["brick", BRICK_PALE], "Front garden": ["brick", BRICK_PALE],
		"Kitchen": ["metro", TILE], "Utility room": ["metro", TILE_BLUE], "Bathroom": ["metro", TILE_BLUE], "WC": ["metro", TILE_GREEN],
		"Guest en-suite": ["metro", TILE], "Upstairs WC": ["metro", TILE_GREEN], "Shower room": ["metro", TILE_BLUE], "En-suite": ["metro", TILE],
		"Laundry": ["metro", TILE], "Dining room": ["paper_stripe", Color(0.8, 0.6, 0.55)], "Living room": ["paper_leaf", Color(0.84, 0.86, 0.74)],
		"Family room": ["paper_leaf", Color(0.9, 0.82, 0.68)], "Den": ["boards", OAK], "Study": ["boards", WALNUT], "Library": ["boards", WALNUT],
		"Home office": ["paper_stripe", Color(0.76, 0.82, 0.86)], "Snug": ["paper_leaf", Color(0.86, 0.72, 0.62)], "Playroom": ["plaster", Color(0.95, 0.86, 0.6)],
		"Kids' bedroom": ["paper_stripe", Color(0.74, 0.86, 0.94)], "Kids' bedroom 2": ["paper_stripe", Color(0.94, 0.8, 0.84)],
		"Nursery": ["paper_leaf", Color(0.95, 0.9, 0.72)], "Teen bedroom": ["plaster", Color(0.62, 0.7, 0.8)], "Main bedroom": ["paper_leaf", Color(0.76, 0.84, 0.88)],
		"Guest bedroom": ["paper_leaf", Color(0.88, 0.84, 0.9)], "Spare bedroom": ["paper_stripe", Color(0.86, 0.88, 0.78)], "Home cinema": ["plaster", Color(0.45, 0.28, 0.32)],
		"Music room": ["paper_stripe", Color(0.84, 0.74, 0.62)], "Craft room": ["plaster", Color(0.84, 0.9, 0.82)], "Games room": ["brick", BRICK],
		"Garage": ["block", Color(0.84, 0.84, 0.82)], "Hallway": ["paper_stripe", Color(0.93, 0.89, 0.8)], "Upstairs landing": ["paper_stripe", Color(0.93, 0.89, 0.8)],
		"Pantry": ["boards", Color(0.86, 0.78, 0.66)], "Mudroom": ["boards", Color(0.78, 0.82, 0.78)], "Storage room": ["block", CREAM]},
	3: {"outside": ["brick", BRICK], "Bakery & deli": ["metro", Color(0.95, 0.91, 0.82)], "Dairy aisle": ["metro", TILE], "Freezer aisle": ["metro", TILE_BLUE],
		"Produce": ["boards", Color(0.74, 0.66, 0.48)], "Storage room": ["block", CREAM], "Service alley": ["brick", BRICK],
		"Car park": ["brick", BRICK_PALE], "Staff room": ["plaster", Color(0.86, 0.88, 0.72)], "Manager's office": ["paper_stripe", Color(0.82, 0.84, 0.82)],
		"Customer service": ["plaster", Color(0.94, 0.86, 0.7)]},
	5: {"outside": ["brick", BRICK], "School yard": ["brick", BRICK], "Classroom A": ["plaster", Color(0.95, 0.89, 0.7)], "Classroom B": ["plaster", Color(0.76, 0.87, 0.9)],
		"Hallway": ["block", Color(0.91, 0.89, 0.82)], "Entrance lobby": ["brick", BRICK_PALE], "Corridor A": ["block", Color(0.91, 0.89, 0.82)],
		"Corridor B": ["block", Color(0.91, 0.89, 0.82)], "Staff corridor": ["block", Color(0.91, 0.89, 0.82)],
		"Gym": ["block", Color(0.88, 0.85, 0.76)], "PE store": ["block", CREAM], "Changing room": ["metro", TILE_BLUE],
		"Cafeteria": ["block", Color(0.93, 0.88, 0.75)], "Kitchen": ["metro", TILE], "Pantry": ["metro", TILE], "Girls' toilets": ["metro", TILE_GREEN],
		"Boys' toilets": ["metro", TILE_BLUE], "Nurse": ["metro", TILE], "Head teacher": ["boards", OAK], "Library": ["paper_stripe", Color(0.8, 0.86, 0.78)],
		"Music room": ["paper_stripe", Color(0.88, 0.8, 0.86)], "Staff room": ["paper_leaf", Color(0.88, 0.88, 0.78)], "Computer lab": ["plaster", Color(0.78, 0.84, 0.88)],
		"Art store": ["plaster", Color(0.95, 0.82, 0.7)], "Meeting room": ["plaster", Color(0.84, 0.88, 0.82)], "Janitor": ["block", CREAM], "Supply room": ["block", CREAM]},
	# Blackhollow Manor (1.33.0): old damask and striped papers inside, grey stone outside and in the yard, brick below stairs
	6: {"*": ["paper_stripe", Color(0.42, 0.24, 0.21)], "outside": ["brick", Color(0.5, 0.47, 0.44)],
		"Entry Foyer": ["paper_leaf", Color(0.44, 0.25, 0.22)], "Grand Hall": ["paper_stripe", Color(0.4, 0.22, 0.2)],
		"Library": ["paper_leaf", Color(0.27, 0.35, 0.29)], "Dining Room": ["paper_leaf", Color(0.5, 0.41, 0.28)],
		"Moonlit Courtyard": ["brick", Color(0.5, 0.47, 0.44)], "Servants' Cellar": ["brick", Color(0.54, 0.41, 0.33)],
		"Flooded Crypt": ["block", Color(0.38, 0.4, 0.39)], "Crypt Vault": ["block", Color(0.36, 0.38, 0.38)],
		"Clockwork Belltower": ["brick", Color(0.42, 0.38, 0.34)]},
	7: {"*": ["metro", Color(0.78, 0.8, 0.74)], "outside": ["concrete", Color(0.34, 0.33, 0.31)],
		"Ticket Concourse": ["metro", Color(0.8, 0.78, 0.68)], "South Platform": ["metro", Color(0.6, 0.72, 0.64)],
		"The Tracks": ["metro", Color(0.6, 0.72, 0.64)], "North Platform": ["metro", Color(0.6, 0.72, 0.64)],
		"Maintenance Tunnels": ["concrete", Color(0.42, 0.42, 0.4)], "Substation": ["block", Color(0.46, 0.47, 0.45)],
		"Signal Control": ["plaster", Color(0.58, 0.6, 0.55)], "Turbine Hall": ["brick", Color(0.5, 0.38, 0.3)],
		"Freight Lift": ["block", Color(0.4, 0.41, 0.4)]},
	8: {"*": ["boards", Color(0.5, 0.42, 0.32)], "outside": ["boards", Color(0.3, 0.27, 0.23)],
		"Pier Gatehouse": ["plaster", Color(0.78, 0.72, 0.6)], "Midway Arcade": ["boards", Color(0.62, 0.22, 0.18)],
		"Cannery": ["brick", Color(0.5, 0.36, 0.3)], "The Boardwalk": ["boards", Color(0.45, 0.38, 0.3)],
		"Tidepool Loop": ["block", Color(0.38, 0.38, 0.36)], "Wrecked Tugboat": ["boards", Color(0.4, 0.34, 0.27)],
		"Cargo Hold": ["block", Color(0.12, 0.12, 0.13)], "Lighthouse Tower": ["plaster", Color(0.86, 0.85, 0.8)],
		"Lantern Room": ["plaster", Color(0.86, 0.85, 0.8)]},
	9: {"*": ["concrete", Color(0.66, 0.64, 0.6)], "outside": ["concrete", Color(0.5, 0.49, 0.46)],
		"Customs Warehouse": ["brick", Color(0.55, 0.38, 0.3)], "Harbor Office": ["block", Color(0.78, 0.8, 0.8)],
		"Customs Office": ["block", Color(0.72, 0.78, 0.8)], "Weigh Station": ["block", Color(0.8, 0.78, 0.7)],
		"Pump House Row": ["concrete", Color(0.6, 0.58, 0.54)]},
	10: {"*": ["plaster", Color(0.88, 0.78, 0.6)], "outside": ["plaster", Color(0.84, 0.74, 0.58)],
		"Town Hall": ["brick", Color(0.62, 0.42, 0.32)], "Wine Cellar": ["brick", Color(0.48, 0.32, 0.26)]},
	11: {"*": ["concrete", Color(0.8, 0.81, 0.8)], "outside": ["concrete", Color(0.7, 0.72, 0.72)],
		"Penthouse Lounge": ["plaster", Color(0.88, 0.86, 0.82)]},
	12: {"*": ["boards", Color(0.52, 0.34, 0.2)], "outside": ["boards", Color(0.48, 0.32, 0.2)],
		"Covered Bridge": ["boards", Color(0.55, 0.2, 0.15)]},
}

const CODE := """
shader_type spatial;
render_mode diffuse_burley;
uniform sampler2DArray detail : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2DArray bumps : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D rooms : source_color, filter_nearest, repeat_disable;     // rgb = colour, a = layer
uniform sampler2D rooms_up : source_color, filter_nearest, repeat_disable;  // the upper floor
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform float reach; uniform float split = 1000.0;
uniform float scales[8];
uniform float tones[8]; // of the light, not of the colour code
uniform bool panel = false; uniform vec3 panel_color : source_color; // the lower wall panelling
uniform float wear = 1.0;
uniform bool textured = true; uniform float bump = 1.0;
uniform bool painted = false; // a mural: the same wall again with a picture on it (MapFlavor), so the bricks show through
uniform sampler2D paint : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
varying vec3 wp; varying vec3 wn;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz); }
void fragment() {
	vec3 n = normalize(wn); vec3 an = abs(n);
	vec3 t; vec3 b; vec2 uv;
	if (an.y > 0.7) { uv = wp.xz; t = vec3(1.0, 0.0, 0.0); b = vec3(0.0, 0.0, 1.0); }
	else if (an.x > an.z) { uv = vec2(wp.z * -sign(n.x), -wp.y); t = vec3(0.0, 0.0, -sign(n.x)); b = vec3(0.0, -1.0, 0.0); }
	else { uv = vec2(wp.x * sign(n.z), -wp.y); t = vec3(sign(n.z), 0.0, 0.0); b = vec3(0.0, -1.0, 0.0); }
	vec2 at = (wp.xz + n.xz * 0.35 + reach) / (reach * 2.0);
	bool upper = wp.y > split;
	vec4 room = upper ? textureLod(rooms_up, at, 0.0) : textureLod(rooms, at, 0.0);
	int layer = int(room.a * 255.0 / 20.0 + 0.5);
	float low = wp.y - (upper ? split : 0.0);
	vec3 col = room.rgb; float rough = 0.85;
	if (panel && layer != 2 && layer != 4 && layer != 5) { // brick, boards and tiles run down to the floor
		col = panel_color;
		if (layer != 3) { layer = 4; } // painted boards under plaster and wallpaper
	}
	if (painted) { vec4 p = texture(paint, UV); col = mix(col, p.rgb, p.a * 0.95); }
	vec2 gx = dFdx(uv); vec2 gy = dFdy(uv);
	if (textured) {
		float s = scales[layer];
		vec4 d = textureGrad(detail, vec3(uv * s, float(layer)), gx * s, gy * s);
		col *= d.rgb; rough = d.a;
		vec3 m = textureGrad(bumps, vec3(uv * s, float(layer)), gx * s, gy * s).xyz * 2.0 - 1.0;
		m.z = sqrt(max(0.0, 1.0 - dot(m.xy, m.xy)));
		vec3 w = normalize(n + (t * m.x - b * m.y) * bump);
		NORMAL = normalize((VIEW_MATRIX * vec4(w, 0.0)).xyz);
		// wear: big soft stains, dirt rising from the floor, short dark scuffs at shoe and trolley height
		float big = textureGrad(noise, uv * 0.11, gx * 0.11, gy * 0.11).r;
		float fine = textureGrad(noise, uv * 0.9, gx * 0.9, gy * 0.9).r;
		float dirt = smoothstep(0.8, 0.05, low) * (0.25 + 0.75 * smoothstep(0.35, 0.7, fine));
		float mark = textureGrad(noise, uv * vec2(0.8, 9.0), gx * 0.8, gy * 9.0).r;
		float scuff = smoothstep(0.69, 0.75, mark) * smoothstep(1.2, 0.6, low) * smoothstep(0.05, 0.2, low) * smoothstep(0.4, 0.55, big);
		col *= 1.0 - 0.1 * smoothstep(0.45, 0.8, big);
		col = mix(col, vec3(0.1, 0.085, 0.065), (dirt * 0.42 + scuff * 0.4) * wear);
		rough = mix(rough, 0.95, dirt * 0.6);
	} else {
		col *= tones[layer];
	}
	ALBEDO = col; ROUGHNESS = rough; SPECULAR = 0.4;
}
"""

const WEAR := {0: 1.0, 1: 0.5, 2: 0.45, 3: 0.8, 5: 0.8, 6: 0.9, 7: 1.0, 8: 1.0, 9: 0.7, 10: 0.6, 11: 0.3, 12: 0.8} # how scruffy each map is

static var current: ShaderMaterial = null # the walls of the map being built; null = plain materials
static var panels: ShaderMaterial = null # the same for the panelling along the foot of the walls
static var _colour := Color.WHITE
static var _panel_colour := Color.WHITE
static var _kind := ""
static var _arrays: Array = [] # [detail, bumps] once made


static func refresh() -> void:
	_arrays.clear()


## Make the wall material for a map. Walls are recognised by the map's own wall colour and surface.
static func begin(d: Dictionary, map_id: int, kind: String) -> void:
	current = null
	panels = null
	if DisplayServer.get_name() == "headless" or not ROOMS.has(map_id):
		return
	_colour = d["wall_color"]
	_kind = kind
	var table: Dictionary = ROOMS[map_id]
	var base: Array = table.get("*", [kind, _colour])
	var reach := float(d["half"]) + 2.0
	var m := ShaderMaterial.new()
	m.resource_name = "mat_" + kind # footsteps and bullet marks ask the material for its kind
	m.shader = Fx.shader("walls", CODE)
	m.set_shader_parameter("reach", reach)
	var two := float(d["wall_h"]) > 5.0
	m.set_shader_parameter("rooms", _lookup(d, table, base, reach, 0.5))
	if two:
		m.set_shader_parameter("rooms_up", _lookup(d, table, base, reach, 4.2))
		m.set_shader_parameter("split", 3.25)
	var scales := PackedFloat32Array()
	for l: Array in LAYERS:
		scales.append(l[1])
	m.set_shader_parameter("scales", scales)
	var tones := PackedFloat32Array()
	for t in TONES:
		tones.append(Color(t, t, t).srgb_to_linear().r)
	m.set_shader_parameter("tones", tones)
	var rich := Materials.quality() >= Materials.QUALITY_MEDIUM
	m.set_shader_parameter("textured", rich)
	m.set_shader_parameter("wear", float(WEAR[map_id]))
	if rich:
		m.set_shader_parameter("bump", 1.0 if Materials.quality() >= Materials.QUALITY_HIGH else 0.6)
		if _arrays.is_empty():
			for end: String in [".png", "_n.png"]:
				var imgs: Array[Image] = []
				for l: Array in LAYERS:
					imgs.append((load(Materials.FOLDER + str(l[0]) + end) as Texture2D).get_image())
				var arr := Texture2DArray.new()
				arr.create_from_images(imgs)
				_arrays.append(arr)
		m.set_shader_parameter("detail", _arrays[0])
		m.set_shader_parameter("bumps", _arrays[1])
		m.set_shader_parameter("noise", MapSky.noise_tex())
	current = m
	if d.has("wainscot_color"):
		_panel_colour = d["wainscot_color"]
		panels = m.duplicate() as ShaderMaterial
		panels.resource_name = "mat_painted"
		panels.set_shader_parameter("panel", true)
		panels.set_shader_parameter("panel_color", _panel_colour)


## The material for a solid, or null when it is not one of the map's walls.
static func for_box(color: Color, kind: String) -> Material:
	return current if current != null and kind in [_kind, "plaster"] and color.is_equal_approx(_colour) else null


## The material for a visual box: the panelling along the foot of the walls, or the piece over a door.
static func for_panel(color: Color, kind: String) -> Material:
	if for_box(color, kind) != null:
		return current
	return panels if panels != null and kind == "painted_metal" and color.is_equal_approx(_panel_colour) else null


static func _lookup(d: Dictionary, table: Dictionary, base: Array, reach: float, y: float) -> Texture2D:
	var n := int(reach * 2.0 * ROOMY)
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	img.fill(_pixel(table.get("outside", base)))
	var fill := func(r: Rect2, look: Array) -> void:
		var a := Vector2i(((r.position + Vector2.ONE * reach) * ROOMY).round())
		var b := Vector2i(((r.end + Vector2.ONE * reach) * ROOMY).round())
		img.fill_rect(Rect2i(a, b - a).intersection(Rect2i(0, 0, n, n)), _pixel(look))
	var list: Array = []
	for r: Array in d.get("room_names", []):
		if y >= float(r[2]) and y <= float(r[3]):
			if (r[0] as Rect2).get_area() > 2000.0: # the grounds around a building: under every room
				fill.call(r[0], table.get(r[1], base))
			else:
				list.append([r[0], table.get(r[1], base)])
	list.reverse() # the first room listed wins, as in MapBuilder.room_at
	for wide: float in [0.32, 0.0]: # some rooms stop a little short of their walls
		for e: Array in list:
			fill.call((e[0] as Rect2).grow(wide), e[1])
	return ImageTexture.create_from_image(img)


static func _pixel(look: Array) -> Color:
	var layer := 0
	for i in LAYERS.size():
		if LAYERS[i][0] == look[0]:
			layer = i
	var c: Color = look[1]
	return Color(c.r, c.g, c.b, float(layer * 20) / 255.0)


## Dirt on the floor along the foot of every ground-floor wall: one thin see-through strip mesh.
static func floor_dirt(map: Node3D, d: Dictionary, map_id: int) -> void:
	if current == null or Materials.quality() < Materials.QUALITY_MEDIUM:
		return
	var half := float(d["half"]) - 0.25
	var faces: Array = [] # [start, end, outwards]
	var add := func(c: Vector2, s: Vector2) -> void:
		var h := s * 0.5
		if s.x > 0.6:
			faces.append([c + Vector2(-h.x, h.y), c + h, Vector2(0, 1)])
			faces.append([c - h, c + Vector2(h.x, -h.y), Vector2(0, -1)])
		if s.y > 0.6:
			faces.append([c + Vector2(h.x, -h.y), c + h, Vector2(1, 0)])
			faces.append([c - h, c + Vector2(-h.x, h.y), Vector2(-1, 0)])
	for w: Vector4 in d["walls"]:
		add.call(Vector2(w.x, w.y), Vector2(w.z, w.w))
	for s in d.get("solids", []):
		var c: Vector3 = s[0]
		var z: Vector3 = s[1]
		if c.y - z.y * 0.5 < 0.06 and z.y > 1.0 and minf(z.x, z.z) < 0.8 and (s[2] as Color).is_equal_approx(_colour):
			add.call(Vector2(c.x, c.z), Vector2(z.x, z.z))
	if (d.get("boundary_style", {}) as Dictionary).is_empty():
		for k in 4:
			var out := Vector2(0, 1).rotated(k * PI * 0.5).round()
			var side := Vector2(out.y, -out.x)
			faces.append([-out * half - side * half, -out * half + side * half, out])
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	for f: Array in faces:
		var a: Vector2 = f[0]
		var b: Vector2 = f[1]
		var o: Vector2 = (f[2] as Vector2) * 0.55
		var u0 := (a.x + a.y) * 0.4
		var u1 := u0 + a.distance_to(b) * 0.4
		var pts := [[a, u0, 0.0], [b, u1, 0.0], [b + o, u1, 1.0], [a + o, u0, 1.0]]
		for i: int in [0, 1, 2, 0, 2, 3]:
			st.set_uv(Vector2(pts[i][1], pts[i][2]))
			st.add_vertex(Vector3((pts[i][0] as Vector2).x, 0.05, (pts[i][0] as Vector2).y))
	var m := StandardMaterial3D.new()
	m.albedo_texture = load(Materials.FOLDER + "grime.png")
	m.albedo_color = Color(1, 1, 1, 0.75 * float(WEAR[map_id]))
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 1.0
	m.metallic_specular = 0.0
	var mi := MeshInstance3D.new()
	mi.name = "FloorDirt"
	mi.mesh = st.commit()
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	map.add_child(mi)
