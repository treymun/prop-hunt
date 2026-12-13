class_name MapLight
extends RefCounted
## How each map is lit (1.22.0): one table of looks, plus what the better graphics settings add on top.
## Brightness (ambient, lamp strength, exposure) is the same on Low, Medium and High, so nobody sees into
## a dark corner better than anyone else. Medium adds reflection probes, High also adds lamp shadows.

## ambient: the light that reaches everywhere (colour, strength by day / at night) and how much of it is
## sky. lamp: strength of the map's lamps by day / at night, and a tint on top of each lamp's own colour.
const LOOKS := [
	{ # Warehouse: cool daylight through the skylights, amber lamps
		"ambient": Color(0.82, 0.87, 0.95), "day": 0.8, "night": 0.3, "sky": 0.25,
		"lamp_day": 0.8, "lamp_night": 0.85, "tint": Color(1.0, 0.94, 0.84)},
	{ # Office: bright, neutral, evenly lit
		"ambient": Color(0.98, 0.95, 0.9), "day": 0.78, "night": 0.26, "sky": 0.08,
		"lamp_day": 1.0, "lamp_night": 0.55, "tint": Color(1.0, 0.98, 0.94)},
	{ # House: warm and homely
		"ambient": Color(1.0, 0.91, 0.8), "day": 0.66, "night": 0.22, "sky": 0.35,
		"lamp_day": 0.75, "lamp_night": 0.42, "tint": Color(1.0, 0.9, 0.74)},
	{ # Supermarket: crisp white shop light
		"ambient": Color(0.93, 0.98, 1.0), "day": 0.82, "night": 0.22, "sky": 0.2,
		"lamp_day": 0.85, "lamp_night": 0.46, "tint": Color(0.96, 1.0, 1.0)},
	{ # Playground: sunshine; lanterns at night
		"ambient": Color(0.9, 0.92, 0.9), "day": 0.62, "night": 0.42, "sky": 0.5,
		"lamp_day": 0.75, "lamp_night": 1.0, "tint": Color(1.0, 0.9, 0.72)},
	{ # School: clear morning light, slightly yellow tubes
		"ambient": Color(1.0, 0.97, 0.9), "day": 0.72, "night": 0.2, "sky": 0.2,
		"lamp_day": 0.85, "lamp_night": 0.36, "tint": Color(1.0, 0.97, 0.86)},
]
const LAMP_SPECULAR := 0.22 # lamps hang close to ceilings and drew white streaks on them
const CEILING_GAP := 1.15 # the light itself sits this far below the ceiling, under the visible lamp
const PROBE_MIN_AREA := 24.0 # m2: rooms smaller than this borrow their neighbour's reflections
const PROBE_MAX := 14
## Visual layer of things that sway all the time. Room lamps leave them out of their shadows: the leaves of
## a whole map are one mesh, so every lamp it reaches would draw its shadows again on every frame.
const MOON := Vector3(-41, -40, 0) # where the moonlight comes from: low enough to fall on walls and to edge what stands against it
const NIGHT_AIR := 0.3 # light from the night sky that reaches everywhere, on top of the map's own
const SWAYING := 4
const DECALS_ON := 1 | SWAYING # what bullet marks, scorch, snow and wet ground lie on (hunters are on 2)
const SHADOW_ROOM_AREA := 20.0 # High: rooms at least this big get a lamp with shadows...
const SHADOW_MAX := 24 # lamps with shadows on one map; each takes 2 of the 64 places, the rest are for flashlights
const SHADOW_BIG_ROOM := 110.0 # ...and two from here up


static func look(map_id: int) -> Dictionary:
	return LOOKS[clampi(map_id, 0, LOOKS.size() - 1)]


## Lamp colour, strength and height. `ceiling` = height of the ceiling above it.
static func place(light: OmniLight3D, map_id: int, night: bool, ceiling: float) -> void:
	var l := look(map_id)
	light.light_color = light.light_color * (l["tint"] as Color)
	light.light_energy *= float(l["lamp_night"] if night else l["lamp_day"])
	light.light_specular = LAMP_SPECULAR
	light.omni_attenuation = 0.85
	light.position.y = minf(light.position.y, ceiling - CEILING_GAP)
	light.set_meta("room_lamp", true)


static func ambient(env: Environment, map_id: int, night: bool) -> void:
	var l := look(map_id)
	env.ambient_light_color = l["ambient"] if not night else (l["ambient"] as Color).lerp(Color(0.5, 0.62, 1.0), 0.6)
	env.ambient_light_energy = float(l["night"]) + NIGHT_AIR if night else float(l["day"])
	env.ambient_light_sky_contribution = float(l["sky"]) if not night else 0.15


## After the map is built: reflections and lamp shadows, room by room.
static func finish(map: Node3D, d: Dictionary, _map_id: int) -> void:
	var q := Materials.quality()
	if DisplayServer.get_name() == "headless":
		return
	_shadow_places(q)
	if q < Materials.QUALITY_MEDIUM:
		return
	var lamps: Array[OmniLight3D] = []
	for c in map.get_children():
		if c is OmniLight3D and c.has_meta("room_lamp"):
			lamps.append(c)
	var rooms: Array = []
	for r: Array in d.get("room_names", []):
		var rect: Rect2 = r[0]
		var y0 := maxf(float(r[2]), 0.0)
		var inside: Array[OmniLight3D] = []
		for l in lamps:
			if rect.has_point(Vector2(l.position.x, l.position.z)) and l.position.y > y0 and l.position.y < float(r[3]):
				inside.append(l)
		if not inside.is_empty(): # no lamp on a ceiling = outdoors, where the sky is the right reflection
			rooms.append([rect, y0, inside])
	rooms.sort_custom(func(a: Array, b: Array) -> bool: return (a[0] as Rect2).get_area() > (b[0] as Rect2).get_area())
	var probes := 0
	var shadows := 0
	for r: Array in rooms:
		var rect: Rect2 = r[0]
		var y0: float = r[1]
		var area := rect.get_area()
		var top: float = (r[2][0] as OmniLight3D).position.y + CEILING_GAP
		if probes < PROBE_MAX and area >= PROBE_MIN_AREA:
			probes += 1
			var p := ReflectionProbe.new()
			p.size = Vector3(rect.size.x + 0.3, top - y0 + 0.5, rect.size.y + 0.3)
			p.position = Vector3(rect.get_center().x, y0 + p.size.y * 0.5 - 0.2, rect.get_center().y)
			p.origin_offset = Vector3(0, 1.7 - (p.size.y * 0.5 - 0.2), 0)
			p.box_projection = true
			p.interior = true
			p.ambient_mode = ReflectionProbe.AMBIENT_DISABLED # keeps the map's own ambient light
			p.update_mode = ReflectionProbe.UPDATE_ONCE
			p.max_distance = 30.0
			p.blend_distance = 0.6
			p.intensity = 0.85
			map.add_child(p)
		if q >= Materials.QUALITY_HIGH and area >= SHADOW_ROOM_AREA:
			var c := rect.get_center()
			var list: Array[OmniLight3D] = r[2]
			list.sort_custom(func(a: OmniLight3D, b: OmniLight3D) -> bool:
				return Vector2(a.position.x, a.position.z).distance_to(c) < Vector2(b.position.x, b.position.z).distance_to(c))
			for i in mini(2 if area >= SHADOW_BIG_ROOM else 1, list.size()):
				var l := list[i if i == 0 else list.size() / 2]
				if l.shadow_enabled or shadows >= SHADOW_MAX:
					continue
				shadows += 1
				l.shadow_enabled = true
				l.shadow_caster_mask = 0xFFFFFFFF & ~SWAYING
				l.shadow_bias = 0.06
				l.shadow_normal_bias = 1.6
				l.shadow_blur = 1.6
				l.shadow_opacity = 0.85
				l.distance_fade_enabled = true
				l.distance_fade_begin = 34.0
				l.distance_fade_length = 8.0
				l.distance_fade_shadow = 20.0
	print("[PH] light: %d lamps, %d with shadows, %d reflection probes" % [lamps.size(), shadows, probes])


## Where lamps and flashlights keep their shadows. Godot's own layout has places of different sizes, and a
## house full of lamps kept swapping them: every shadow was drawn again on every frame (the House on High ran
## at half speed). With equal places nobody swaps, and a shadow is only redrawn when something in it moves.
static func _shadow_places(q: int) -> void:
	var view := (Engine.get_main_loop() as SceneTree).root
	var high := q >= Materials.QUALITY_HIGH
	view.positional_shadow_atlas_size = 8192 if high else 4096
	view.positional_shadow_atlas_quad_0 = Viewport.SHADOW_ATLAS_QUADRANT_SUBDIV_16 if high else Viewport.SHADOW_ATLAS_QUADRANT_SUBDIV_4
	view.positional_shadow_atlas_quad_1 = Viewport.SHADOW_ATLAS_QUADRANT_SUBDIV_16 if high else Viewport.SHADOW_ATLAS_QUADRANT_SUBDIV_4
	view.positional_shadow_atlas_quad_2 = Viewport.SHADOW_ATLAS_QUADRANT_SUBDIV_16
	view.positional_shadow_atlas_quad_3 = Viewport.SHADOW_ATLAS_QUADRANT_SUBDIV_16 if high else Viewport.SHADOW_ATLAS_QUADRANT_SUBDIV_64
