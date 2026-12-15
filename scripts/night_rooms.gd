class_name NightRooms
extends RefCounted
## Night that feels like night indoors (1.32.0, the plan T4). Each room is lit, dim or dark, drawn fresh every round from one
## number the server sends (Game.night_seed), so everybody sees exactly the same rooms, on Low, Medium and High alike, and
## nothing is built again for it. About half the rooms are lit, a quarter dim (one lamp, low), a quarter dark (moonlight
## through the windows and the hunters' flashlights). Where the props and the hunters start is never dark; corridors and big
## halls are at least dim; stores, toilets and cupboards would rather be dark; never more than two dark rooms side by side.
## Outdoors and the maps without rooms keep their lamps. A lamp that is off looks off: its bulb goes dark too.

const LIT := 0
const DIM := 1
const DARK := 2
const NAMES := ["lit", "dim", "dark"]
const LIT_ENERGY := 0.85 # of the lamp's night strength: warm pools of light, not brighter than by day
const DIM_ENERGY := 0.3 # the one lamp left on in a dim room
const HALL := 110.0 # m2: a room this big is at least dim
const DARK_LIKES := ["WC", "toilet", "Toilet", "Storage", "store", "Store", "cupboard", "Cupboard", "Pantry", "Linen", "Utility",
	"Boiler", "Cellar", "Janitor", "Cleaner", "Archive", "Server", "Box room", "Shed", "Walk-in", "Freezer", "Cold"]
const OUTDOORS := ["garden", "Garden", "lawn", "Car park", "alley", "yard", "Yard", "court", "Court", "Field", "Patio", "Driveway"]
const AT_LEAST_DIM := ["corridor", "Corridor", "Hallway", "hallway", "passage", "Passage", "Aisles", "Lobby", "Reception", "Stair",
	"stair", "Entrance", "Foyer", "Landing"]

static var _off_mat: StandardMaterial3D


## The draw for this round: room index -> LIT, DIM or DARK. `seed_` = Game.night_seed (the start pair is in its low 4 bits).
static func draw(map_id: int, seed_: int) -> Array:
	var d: Dictionary = MapBuilder.defs()[clampi(map_id, 0, MapBuilder.count() - 1)]
	var rooms: Array = d.get("room_names", [])
	var out: Array = []
	out.resize(rooms.size())
	out.fill(LIT)
	if rooms.is_empty():
		return out
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([map_id, seed_ >> 4])
	var pairs := MapBuilder.spawn_pairs(map_id)
	var pair: Array = pairs[clampi(seed_ & 15, 0, pairs.size() - 1)]
	var starts := [pair[0] as Vector3, pair[1] as Vector3]
	for i in rooms.size():
		var r: Array = rooms[i]
		var rect: Rect2 = r[0]
		var nm := str(r[1])
		var roll := rng.randf()
		if _any(nm, OUTDOORS):
			continue # (lit stands for "as it was")
		if _any(nm, DARK_LIKES):
			roll = roll * 0.6 + 0.4 # 40 % of them dark, against 25 % of the rest
		var mood := LIT if roll < 0.5 else (DIM if roll < 0.75 else DARK)
		if mood == DARK and (rect.get_area() >= HALL or _any(nm, AT_LEAST_DIM)):
			mood = DIM
		for s: Vector3 in starts:
			if rect.grow(1.5).has_point(Vector2(s.x, s.z)) and s.y + 0.3 >= float(r[2]) and s.y <= float(r[3]):
				mood = LIT
		if mood == DARK and _dark_beside(rooms, out, i) >= 2:
			mood = DIM
		out[i] = mood
	return out


## Lights the map's rooms for this round's draw (every peer, at night only).
static func apply(map: Node3D, map_id: int, seed_: int) -> void:
	if map == null:
		return
	var d: Dictionary = MapBuilder.defs()[clampi(map_id, 0, MapBuilder.count() - 1)]
	var rooms: Array = d.get("room_names", [])
	if rooms.is_empty() or MapLight.look(map_id).has("open"): # (the playground is all outdoors)
		return
	var moods := draw(map_id, seed_)
	var by_room := {} # room index -> its lamps
	for c in map.get_children():
		if not (c is OmniLight3D and c.has_meta("room_lamp")):
			continue
		var l := c as OmniLight3D
		if not l.has_meta("night_base"):
			l.set_meta("night_base", l.light_energy)
		var i := _room_of(rooms, l.position + Vector3.DOWN * 0.5)
		if i < 0 or _any(str(rooms[i][1]), OUTDOORS): # under the sky: as it was
			_lamp(l, float(l.get_meta("night_base")))
			continue
		(by_room.get_or_add(i, []) as Array).append(l)
	var counts := [0, 0, 0]
	for i: int in by_room:
		var lamps: Array = by_room[i]
		lamps.sort_custom(func(a: OmniLight3D, b: OmniLight3D) -> bool: return a.position.x + a.position.z * 0.01 < b.position.x + b.position.z * 0.01)
		var mood: int = moods[i]
		counts[mood] += 1
		for k in lamps.size():
			var l: OmniLight3D = lamps[k]
			var base := float(l.get_meta("night_base"))
			match mood:
				LIT:
					_lamp(l, base * LIT_ENERGY)
				DIM:
					_lamp(l, base * DIM_ENERGY if k == lamps.size() / 2 else 0.0)
				DARK:
					_lamp(l, 0.0)
	print("[PH] %s: night rooms %d lit, %d dim, %d dark (draw %d)" % [Net.local_name, counts[LIT], counts[DIM], counts[DARK], seed_])


## The mood of the room at `at` this round, for bots and tests: LIT outdoors.
static func mood_at(map_id: int, seed_: int, at: Vector3) -> int:
	var rooms: Array = MapBuilder.defs()[clampi(map_id, 0, MapBuilder.count() - 1)].get("room_names", [])
	var i := _room_of(rooms, at)
	return LIT if i < 0 else int(draw(map_id, seed_)[i])


## Under a roof (a room that is not a garden, a yard or a car park): the rain sounds further away there.
static func indoors(map_id: int, at: Vector3) -> bool:
	if MapLight.look(map_id).has("open"):
		return false
	var rooms: Array = MapBuilder.defs()[clampi(map_id, 0, MapBuilder.count() - 1)].get("room_names", [])
	var i := _room_of(rooms, at)
	return i >= 0 and not _any(str(rooms[i][1]), OUTDOORS)


static func _lamp(l: OmniLight3D, energy: float) -> void:
	l.light_energy = energy
	l.visible = energy > 0.0
	var bulb := l.get_meta("bulb") as MeshInstance3D if l.has_meta("bulb") else null
	if bulb == null or not is_instance_valid(bulb):
		return
	if not bulb.has_meta("lit_mat"):
		bulb.set_meta("lit_mat", bulb.material_override)
	bulb.material_override = bulb.get_meta("lit_mat") if energy > 0.0 else _off()


## A bulb that is off: pale frosted glass, no glow.
static func _off() -> StandardMaterial3D:
	if _off_mat == null:
		_off_mat = StandardMaterial3D.new()
		_off_mat.albedo_color = Color(0.62, 0.6, 0.56)
		_off_mat.roughness = 0.35
		_off_mat.metallic_specular = 0.6
	return _off_mat


static func _room_of(rooms: Array, at: Vector3) -> int:
	for i in rooms.size():
		var r: Array = rooms[i]
		if at.y >= float(r[2]) and at.y <= float(r[3]) and (r[0] as Rect2).has_point(Vector2(at.x, at.z)):
			return i
	return -1


static func _any(text: String, words: Array) -> bool:
	for w: String in words:
		if text.contains(w):
			return true
	return false


## How many rooms touching room `i` (same floor) are already dark.
static func _dark_beside(rooms: Array, moods: Array, i: int) -> int:
	var me: Array = rooms[i]
	var near := (me[0] as Rect2).grow(0.4)
	var n := 0
	for j in i:
		var r: Array = rooms[j]
		if int(moods[j]) == DARK and near.intersects(r[0]) and absf(float(r[2]) - float(me[2])) < 0.5:
			n += 1
	return n
