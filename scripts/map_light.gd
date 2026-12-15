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
	{ # Playground: sunshine; lanterns at night ("open": hardly a room on it, so nothing to even out)
		"open": true,
		"ambient": Color(0.9, 0.92, 0.9), "day": 0.62, "night": 0.42, "sky": 0.5,
		"lamp_day": 0.75, "lamp_night": 1.0, "tint": Color(1.0, 0.9, 0.72)},
	{ # School: clear morning light, slightly yellow tubes
		"ambient": Color(1.0, 0.97, 0.9), "day": 0.72, "night": 0.2, "sky": 0.2,
		"lamp_day": 0.85, "lamp_night": 0.36, "tint": Color(1.0, 0.97, 0.86)},
	{ # Blackhollow Manor (1.33.0): candles and coals against blue moonlight
		"ambient": Color(0.72, 0.78, 1.0), "day": 0.5, "night": 0.56, "sky": 0.3,
		"lamp_day": 1.2, "lamp_night": 1.45, "tint": Color(1.0, 0.86, 0.68)},
]
## The same room was brighter on Low than on High: High draws soft shadows in every corner and keeps lamps behind walls (1.28.0).
## [Low, Medium, High] lamps and light from everywhere, so that a room is as bright for everyone. Measured: tools/fair_check.gd.
const EVEN_LAMPS: Array[float] = [0.9, 1.0, 1.12]
const EVEN_AIR: Array[float] = [0.97, 1.0, 1.08]
## (1.32.0) The same at night on a map of rooms, where little light from the sky fills the corners any more (NIGHT_AIR_ROOMS):
## High's bounce light then made small lit rooms brighter, and its lamp shadows left what stands behind a partition darker.
const EVEN_LAMPS_NIGHT: Array[float] = [0.95, 1.0, 0.98]
const NIGHT_AIR_EVEN: Array[float] = [1.0, 1.0, 1.8] # (times NIGHT_AIR_ROOMS)
const NIGHT_BOUNCE := 0.45 # High's bounce light at night (0.8 by day)...
const NIGHT_SHADOW := 0.6 # ...and how dark its lamps' shadows are (0.85 by day)
const ROOM := 40.0 # m2: a room this small needs all of it...
const HALL := 250.0 # ...and one this big hardly any: its corners are far away
const LAMP_SPECULAR := 0.22 # lamps hang close to ceilings and drew white streaks on them
const FADE := 0.85 # how lamps get weaker with distance
const LEAK_BACK := 0.8 # how much of the light that shadows took from the rooms behind a wall they get back
const LEAK_MIN := 0.04 # less lost light than this nobody misses
const LEAK_MOST := 1.8 # a lamp gets at most this many times brighter for it
const CEILING_GAP := 1.15 # the light itself sits this far below the ceiling, under the visible lamp
const PROBE_MIN_AREA := 24.0 # m2: rooms smaller than this borrow their neighbour's reflections
const PROBE_MAX := 14
## Visual layer of things that sway all the time. Room lamps leave them out of their shadows: the leaves of
## a whole map are one mesh, so every lamp it reaches would draw its shadows again on every frame.
const MOON := Vector3(-41, -40, 0) # where the moonlight comes from: low enough to fall on walls and to edge what stands against it
const NIGHT_AIR := 0.3 # light from the night sky that reaches everywhere, on top of the map's own...
const NIGHT_AIR_ROOMS := 0.05 # ...on a map of rooms (1.32.0): it lit the dark rooms as much as the lamps did (NightRooms)
const SWAYING := 4
const DECALS_ON := 1 | SWAYING # what bullet marks, scorch, snow and wet ground lie on (hunters are on 2)
const SHADOW_ROOM_AREA := 20.0 # High: rooms at least this big get a lamp with shadows...
const SHADOW_MAX := 24 # lamps with shadows on one map; each takes 2 of the 64 places, the rest are for flashlights
const SHADOW_BIG_ROOM := 110.0 # ...and two from here up


static func look(map_id: int) -> Dictionary:
	return LOOKS[clampi(map_id, 0, LOOKS.size() - 1)]


## How much of EVEN_LAMPS a lamp needs: all of it in a small room, little in a hall, none under the sky.
static func _small(map_id: int, at: Vector3) -> float:
	var area := 0.0
	for r: Array in MapBuilder.defs()[map_id].get("room_names", []):
		if (r[0] as Rect2).has_point(Vector2(at.x, at.z)) and at.y >= float(r[2]) and at.y <= float(r[3]):
			area = (r[0] as Rect2).get_area()
			break
	return clampf(inverse_lerp(HALL, ROOM, area), 0.25, 1.0) if area > 0.0 else 0.0


## Lamp colour, strength and height. `ceiling` = height of the ceiling above it.
static func place(light: OmniLight3D, map_id: int, night: bool, ceiling: float, outside := false) -> void:
	var l := look(map_id)
	light.light_color = light.light_color * (l["tint"] as Color)
	var table: Array[float] = EVEN_LAMPS_NIGHT if night else EVEN_LAMPS
	var even := 1.0 if outside or l.has("open") else lerpf(1.0, table[Materials.quality()], _small(map_id, light.position))
	light.light_energy *= float(l["lamp_night"] if night else l["lamp_day"]) * even
	light.set_meta("even", even)
	light.light_specular = LAMP_SPECULAR
	light.omni_attenuation = FADE
	light.position.y = minf(light.position.y, ceiling - CEILING_GAP)
	light.set_meta("room_lamp", true)
	light.set_meta("night", night)


static func ambient(env: Environment, map_id: int, night: bool) -> void:
	var l := look(map_id)
	env.ambient_light_color = l["ambient"] if not night else (l["ambient"] as Color).lerp(Color(0.5, 0.62, 1.0), 0.6)
	var even: float = 1.0 if l.has("open") else EVEN_AIR[Materials.quality()]
	env.ambient_light_energy = float(l["night"]) * even + (NIGHT_AIR if l.has("open") else NIGHT_AIR_ROOMS * NIGHT_AIR_EVEN[Materials.quality()]) if night else float(l["day"]) * even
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
				l.shadow_opacity = NIGHT_SHADOW if l.get_meta("night", false) and not look(_map_id).has("open") else 0.85
				l.distance_fade_enabled = true
				l.distance_fade_begin = 34.0
				l.distance_fade_length = 8.0
				l.distance_fade_shadow = 20.0
	if shadows > 0:
		var leaks := Leaks.new()
		leaks.name = "Leaks"
		leaks.map_id = _map_id
		map.add_child(leaks)
	print("[PH] light: %d lamps, %d with shadows, %d reflection probes" % [lamps.size(), shadows, probes])


## A lamp without shadows also shines through walls, and that is how Low and Medium light many small rooms beside a big one. On High
## the lamp with shadows stops at the wall, and those rooms were far darker (1.28.0). Their own lamps burn that much brighter instead
## (an extra lamp for every room cost 12 % of the frame rate in the House); only a room without a lamp gets one that nobody sees.
## Waits for the first physics step: only then can it ask what stands between.
class Leaks extends Node:
	var map_id := 0

	func _physics_process(_delta: float) -> void:
		set_physics_process(false)
		var map := get_parent() as Node3D
		var space := map.get_world_3d().direct_space_state
		var all_: Array[OmniLight3D] = []
		for c in map.get_children():
			if c is OmniLight3D and c.has_meta("room_lamp"):
				all_.append(c)
		var more := {} # lamp -> how many times brighter
		var made := 0
		for r: Array in MapBuilder.defs()[map_id].get("room_names", []):
			var rect: Rect2 = r[0]
			var low := maxf(float(r[2]), 0.0)
			var mid := Vector3(rect.get_center().x, low + 1.4, rect.get_center().y)
			var lost := 0.0
			var here := 0.0
			var tone := Color(0, 0, 0)
			var own: Array[OmniLight3D] = []
			for l in all_:
				var inside := rect.has_point(Vector2(l.position.x, l.position.z)) and l.position.y > low and l.position.y < float(r[3])
				if inside:
					own.append(l)
				elif not l.shadow_enabled or l.position.distance_to(mid) > l.omni_range:
					continue
				var dark := 0.0
				for k: Vector2 in [Vector2.ZERO, Vector2(0.3, 0.3), Vector2(-0.3, 0.3), Vector2(0.3, -0.3), Vector2(-0.3, -0.3)]:
					var at := mid + Vector3(k.x * rect.size.x, 0, k.y * rect.size.y)
					var light := 0.2 * MapLight.reach(l.position.distance_to(at), l.omni_range)
					if inside:
						here += light * l.light_energy
					elif not space.intersect_ray(PhysicsRayQueryParameters3D.create(l.position, at, PH.LAYER_WORLD)).is_empty():
						dark += light
				var e := dark * l.light_energy / float(l.get_meta("even", 1.0)) * l.shadow_opacity * MapLight.LEAK_BACK
				lost += e
				tone += l.light_color * e
			if lost < MapLight.LEAK_MIN:
				continue
			if here > 0.0:
				for l in own:
					more[l] = maxf(float(more.get(l, 1.0)), minf(1.0 + lost / here, MapLight.LEAK_MOST))
				continue
			var top := minf(low + 2.5, float(r[3]) - 0.2)
			var fill := OmniLight3D.new()
			fill.omni_range = clampf(rect.size.length() * 0.75, 3.0, 12.0)
			fill.omni_attenuation = MapLight.FADE
			fill.light_specular = 0.0
			fill.light_color = Color(tone.r / lost, tone.g / lost, tone.b / lost)
			fill.light_energy = lost / maxf(MapLight.reach(top - low - 1.0, fill.omni_range), 0.1)
			fill.position = Vector3(mid.x, top, mid.z)
			map.add_child(fill)
			made += 1
		for l: OmniLight3D in more:
			l.light_energy *= float(more[l])
			if l.has_meta("full"): # (MapWeather goes back to this one)
				l.set_meta("full", float(l.get_meta("full")) * float(more[l]))
			var rooms := MapRooms.of(map)
			if rooms != null and rooms._tired == l: # (so does the one that flickers)
				rooms._tired_energy *= float(more[l])
		print("[PH] light: what stopped at walls comes back: %d lamps brighter, %d hidden ones" % [more.size(), made])


## How much of a lamp arrives `d` metres away (the engine's own formula).
static func reach(d: float, range_: float) -> float:
	var n := d / range_
	var edge := maxf(1.0 - n * n * n * n, 0.0)
	return edge * edge * pow(maxf(d, 0.0001), -FADE)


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
