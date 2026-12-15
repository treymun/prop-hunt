extends MapBuilder
## Map 5: School. The whole layout as data, moved out of scripts/map.gd in 1.31.2 (one file per map).
## MapBuilder.defs() reads `def()` (map ids follow MapBuilder.MAP_FILES), MapDressing adds to it, MapBuilder.build() builds
## it; what each key means is written at the top of scripts/map.gd. The helpers of map.gd are this file's own (it extends
## MapBuilder), so they are called without a prefix.

## Classroom A is classroom B mirrored about the x = -8 divider: add a decoy at a B-wing
## position, mirrored when m is -1 (yaw mirrors with it).
static func _mx(fixed: Array, m: float, id: int, pos: Vector3, yaw: float) -> void:
	fixed.append([id, _mxv(m, pos), fmod(yaw * m + 720.0, 360.0)])


static func _mxv(m: float, v: Vector3) -> Vector3:
	return Vector3(-8.0 + m * (v.x + 8.0), v.y, v.z)


static func def() -> Dictionary:
	var wall := Color(0.88, 0.86, 0.8)
	var desk := Color(0.74, 0.62, 0.44)
	var wood := Color(0.52, 0.38, 0.24)
	var dark_wood := Color(0.34, 0.23, 0.14)
	var steel := Color(0.55, 0.57, 0.6)
	var cream := Color(0.86, 0.85, 0.8)
	var chalk := Color(0.93, 0.94, 0.9)
	var wain := Color(0.38, 0.5, 0.58)
	var trim := Color(0.14, 0.19, 0.27)
	var ceil_tile := Color(0.84, 0.83, 0.78)
	var ceil_warm := Color(0.88, 0.86, 0.8)
	var ceil_cool := Color(0.82, 0.84, 0.85)
	var ceil_gym := Color(0.46, 0.49, 0.52)
	var ceil_seam := Color(0.62, 0.63, 0.61)
	var frame := Color(0.23, 0.18, 0.14)
	var warm := Color(1.0, 0.93, 0.82)
	var cool := Color(0.86, 0.94, 1.0)
	var green_exit := Color(0.12, 0.35, 0.18)
	# School-pass props are looked up by name so parallel prop additions can never shift an id.
	var school_chair := PropLibrary.id_of("School Chair")
	var textbooks := PropLibrary.id_of("Textbook Stack")
	var pencil_cup := PropLibrary.id_of("Pencil Cup")
	var book_bag := PropLibrary.id_of("Book Bag")
	var trophy_case := PropLibrary.id_of("Trophy Cabinet")
	var gym_mat := PropLibrary.id_of("Gym Mat")
	var hurdle := PropLibrary.id_of("Hurdle")
	var fountain := PropLibrary.id_of("Water Fountain")
	var easel := PropLibrary.id_of("Art Easel")
	var piano := PropLibrary.id_of("Upright Piano")
	var bike_rack := PropLibrary.id_of("Bike Rack")
	var id_park_lamp := PropLibrary.id_of("Park Lamp")
	var id_car := PropLibrary.id_of("Car")
	var walls: Array = []
	var solids: Array = []
	var platforms: Array = []
	var blocks: Array = []
	var fixed: Array = []
	var panels: Array = []
	var windows: Array = []
	var marks: Array = []
	var hang: Array = []
	var signs: Array = []
	var bushes: Array = []
	var trees: Array = []
	var hoops: Array = []
	var beams: Array = []
	var dressing: Array = []
	var doorways := [
		[Vector2(-15, -4), 2.0, "x"], [Vector2(-1, -4), 2.0, "x"], [Vector2(13, -4), 2.0, "x"],
		[Vector2(-13, 4), 2.0, "x"], [Vector2(3, 4), 2.0, "x"],
		[Vector2(-13, 20), 2.0, "x"], # cafeteria back door to the school yard
		[Vector2(24, 0), 4.0, "z"],
	]

	# --- shell: interior partitions stay full walls, the outside faces are built with real
	# window openings (sill + header keep collision) so the glass shows sky, trees and yard.
	walls.append_array([
		# hallway north wall: classroom A door -16..-14, classroom B -2..0, staff 12..14
		Vector4(-20, -4, 8, 0.4), Vector4(-8, -4, 12, 0.4), Vector4(6, -4, 12, 0.4), Vector4(19, -4, 10, 0.4),
		# hallway south wall: cafeteria door -14..-12, gym door 2..4
		Vector4(-19, 4, 10, 0.4), Vector4(-5, 4, 14, 0.4), Vector4(14, 4, 20, 0.4),
		# classroom dividers and cafeteria/gym divider
		Vector4(-8, -12, 0.4, 16), Vector4(8, -12, 0.4, 16), Vector4(-1, 12, 0.4, 16),
	])
	_holed_wall(walls, solids, panels, "x", -20.0, -24.0, 24.0,
		[[-23.4, -20.6], [-17.2, -14.8], [-10.8, -8.2], [-7.7, -5.3], [-1.2, 1.2], [4.8, 7.2], [10.0, 13.0], [19.6, 22.8]],
		wall, "plaster", wain, trim, 1.0)
	_holed_wall(walls, solids, panels, "x", 20.0, -24.0, -14.0, [[-22.2, -19.6], [-17.4, -14.8]], # one each: a single window straddled the pantry wall
		wall, "plaster", wain, trim, -1.0)
	_holed_wall(walls, solids, panels, "x", 20.0, -12.0, 24.0,
		[[-7.7, -4.3], [3.5, 6.5], [13.5, 16.5]],
		wall, "plaster", wain, trim, -1.0)
	_holed_wall(walls, solids, panels, "z", -24.0, -20.0, 20.0,
		[[-19.4, -16.4], [-9.5, -6.5], [15.4, 18.6]],
		wall, "plaster", wain, trim, 1.0)
	_holed_wall(walls, solids, panels, "z", 24.0, -20.0, -2.0, [[-13.6, -10.4]],
		wall, "plaster", wain, trim, -1.0)
	_holed_wall(walls, solids, panels, "z", 24.0, 2.0, 20.0, [[6.5, 9.5], [13.5, 16.5]],
		wall, "plaster", wain, trim, -1.0)

	# --- ceilings: a real roof liner over every room, on the same 4.03 m plane so the
	# wall tops meet it. The gym keeps two glazed skylights between steel bands.
	platforms.append({"r": Vector4(-16.1, -12.0, 16.2, 16.0), "y": 4.03, "t": 0.14,
		"color": ceil_tile, "mat": "painted"})
	platforms.append({"r": Vector4(0.0, -12.0, 16.0, 16.0), "y": 4.03, "t": 0.14,
		"color": ceil_cool, "mat": "painted"})
	platforms.append({"r": Vector4(16.1, -12.0, 16.2, 16.0), "y": 4.03, "t": 0.14,
		"color": ceil_warm, "mat": "painted"})
	platforms.append({"r": Vector4(0.0, 0.0, 48.4, 8.0), "y": 4.03, "t": 0.14,
		"color": ceil_tile, "mat": "painted"})
	platforms.append({"r": Vector4(-12.6, 12.0, 23.2, 16.0), "y": 4.03, "t": 0.14,
		"color": ceil_warm, "mat": "painted"})
	# Gym roof bands + two 3x3 clear skylights (x 2.5-5.5, 10.5-13.5).
	platforms.append({"r": Vector4(11.6, 7.0, 25.2, 6.0), "y": 4.03, "t": 0.14,
		"color": ceil_gym, "mat": "painted_metal"})
	platforms.append({"r": Vector4(11.6, 16.6, 25.2, 7.2), "y": 4.03, "t": 0.14,
		"color": ceil_gym, "mat": "painted_metal"})
	for band: Array in [[0.75, 3.5], [8.0, 5.0], [18.85, 10.7]]:
		platforms.append({"r": Vector4(float(band[0]), 11.5, float(band[1]), 3.0), "y": 4.03, "t": 0.14,
			"color": ceil_gym, "mat": "painted_metal"})
	for sx: float in [4.0, 12.0]: # (a third straddled the PE store wall and let in slivers of sun)
		panels.append([Vector3(sx, 4.005, 11.5), Vector3(3.0, 0.03, 3.0),
			Color(0.6, 0.78, 0.94, 0.6), "glass"])
		panels.append([Vector3(sx, 3.975, 9.95), Vector3(3.26, 0.1, 0.18), Color(0.24, 0.27, 0.3), "metal"])
		panels.append([Vector3(sx, 3.975, 13.05), Vector3(3.26, 0.1, 0.18), Color(0.24, 0.27, 0.3), "metal"])
		panels.append([Vector3(sx - 1.54, 3.975, 11.5), Vector3(0.18, 0.1, 3.26), Color(0.24, 0.27, 0.3), "metal"])
		panels.append([Vector3(sx + 1.54, 3.975, 11.5), Vector3(0.18, 0.1, 3.26), Color(0.24, 0.27, 0.3), "metal"])
		panels.append([Vector3(sx, 3.97, 11.5), Vector3(0.06, 0.08, 3.0), Color(0.3, 0.33, 0.35), "metal"])
	# Roof deck seams and rooftop plant, visible from the overhead/free-camera views.
	for seam_z: float in [-18.0, -12.0, -6.0, 0.0, 6.0, 12.0, 18.0]:
		panels.append([Vector3(0, 4.115, seam_z), Vector3(47.2, 0.012, 0.07), Color(0.56, 0.57, 0.55), "painted_metal"])
	for seam_x: float in [-16.0, -8.0, 8.0, 16.0]:
		panels.append([Vector3(seam_x, 4.115, 0.0), Vector3(0.07, 0.012, 38.0), Color(0.56, 0.57, 0.55), "painted_metal"])
	for ac: Vector3 in [Vector3(-14.0, 0, -10.0), Vector3(15.0, 0, -14.0),
			Vector3(9.0, 0, 15.0), Vector3(-16.0, 0, 13.0)]:
		panels.append([ac + Vector3(0, 4.38, 0), Vector3(1.8, 0.55, 1.25), Color(0.55, 0.57, 0.58), "metal"])
		panels.append([ac + Vector3(0, 4.67, 0), Vector3(1.4, 0.06, 0.9), Color(0.34, 0.36, 0.37), "metal"])
		panels.append([ac + Vector3(0.4, 4.38, 0.63), Vector3(0.7, 0.36, 0.03), Color(0.25, 0.27, 0.28), "metal"])
	for vent: Vector3 in [Vector3(-4.0, 0, -16.0), Vector3(4.0, 0, 10.0), Vector3(20.0, 0, -3.0)]:
		panels.append([vent + Vector3(0, 4.22, 0), Vector3(0.7, 0.25, 0.7), Color(0.42, 0.45, 0.46), "metal"])
		panels.append([vent + Vector3(0, 4.36, 0), Vector3(0.86, 0.05, 0.86), Color(0.3, 0.32, 0.33), "metal"])
	# Acoustic ceiling grid lines, kept under the slabs so the rooms read as fitted-out ceilings.
	for gx: float in [-22.0, -18.0, -14.0, -10.0]:
		panels.append([Vector3(gx, 3.952, -12.0), Vector3(0.025, 0.012, 16.0), ceil_seam, "painted"])
	for gz: float in [-19.0, -15.0, -11.0, -7.0]:
		panels.append([Vector3(-16.0, 3.952, gz), Vector3(16.0, 0.012, 0.025), ceil_seam, "painted"])
		panels.append([Vector3(0.0, 3.952, gz), Vector3(16.0, 0.012, 0.025), ceil_seam, "painted"])
		panels.append([Vector3(16.0, 3.952, gz), Vector3(16.0, 0.012, 0.025), ceil_seam, "painted"])
	for gx2: float in [-7.0, -3.0, 1.0, 5.0]:
		panels.append([Vector3(gx2, 3.952, -12.0), Vector3(0.025, 0.012, 16.0), ceil_seam, "painted"])
	for gx3: float in [9.0, 13.0, 17.0, 21.0]:
		panels.append([Vector3(gx3, 3.952, -12.0), Vector3(0.025, 0.012, 16.0), ceil_seam, "painted"])
	for gx4: float in [-22.0, -18.0, -14.0, -10.0, -6.0, -2.0, 2.0, 6.0, 10.0, 14.0, 18.0, 22.0]:
		panels.append([Vector3(gx4, 3.952, 0.0), Vector3(0.025, 0.012, 8.0), ceil_seam, "painted"])
	for gx5: float in [-20.0, -16.0, -12.0, -8.0, -4.0]:
		panels.append([Vector3(gx5, 3.952, 12.0), Vector3(0.025, 0.012, 16.0), ceil_seam, "painted"])
	for gz2: float in [7.0, 11.0, 15.0, 19.0]:
		panels.append([Vector3(-12.6, 3.952, gz2), Vector3(23.2, 0.012, 0.025), ceil_seam, "painted"])


	# --- Classroom B wing (map prop rework, docs/MAP_PROP_REFERENCE.md): the old 16 x 16 m
	# art room is now a 12 x 9 m classroom facing a board on its west wall, plus a music room,
	# a library, an art store and a science prep room off a short corridor from the hallway.
	# Desks, shelves and counters stay square; chairs, bags and boxes get real variation.
	var lunchbox := PropLibrary.id_of("Lunchbox")
	var pencil_case := PropLibrary.id_of("Pencil Case")
	var bottle := PropLibrary.id_of("Water Bottle")
	var binders := PropLibrary.id_of("Binders")
	var music_stand := PropLibrary.id_of("Music Stand")
	var snare := PropLibrary.id_of("Snare Drum")
	var guitar_stand := PropLibrary.id_of("Guitar Stand")
	var bean_bag := PropLibrary.id_of("Bean Bag")
	var rj := RandomNumberGenerator.new()
	rj.seed = 51213
	walls.append_array([
		Vector4(-4.9, -11.0, 6.2, 0.4), Vector4(2.575, -11.0, 5.55, 0.4), Vector4(7.325, -11.0, 1.35, 0.4),
		Vector4(-2.4, -9.625, 0.4, 2.75), Vector4(-2.4, -5.475, 0.4, 2.95),
		Vector4(0.4, -9.625, 0.4, 2.75), Vector4(0.4, -5.475, 0.4, 2.95),
		Vector4(4.0, -19.325, 0.4, 1.35), Vector4(4.0, -14.175, 0.4, 6.35),
		Vector4(6.8, -15.6, 2.4, 0.4),
	])
	doorways.append_array([
		[Vector2(-1.0, -11.0), 1.6, "x"], [Vector2(6.0, -11.0), 1.3, "x"],
		[Vector2(-2.4, -7.6), 1.3, "z"], [Vector2(0.4, -7.6), 1.3, "z"],
		[Vector2(4.0, -18.0), 1.3, "z"], [Vector2(4.9, -15.6), 1.3, "x"],
	])

	# Classrooms B and A share one layout: A is B mirrored about the x = -8 divider (both
	# boards hang on it), with its own seed so chairs and desk clutter differ.
	for m: float in [1.0, -1.0]:
		rj.seed = 51213 if m > 0.0 else 61213
		var seat_spots: Array = []
		if m < 0.0:
			# Classroom B: teacher's corner by the board (north-west).
			blocks.append({"r": Vector4(-8.0 + m * 1.8, -18.3, 0.7, 1.5), "h": 0.76, "color": desk, "mat": "wood"})
			_mx(fixed, m, 14, Vector3(-7.15, 0, -18.25), 90.0 + rj.randf_range(-30.0, 30.0)) # teacher chair
			_mx(fixed, m, 18, Vector3(-6.25, 0.76, -18.55), 270)
			_mx(fixed, m, binders, Vector3(-6.2, 0.76, -17.85), 268)
			_mx(fixed, m, pencil_cup, Vector3(-6.0, 0.76, -18.95), 0)
			_mx(fixed, m, 44, Vector3(-7.35, 0, -19.45), rj.randf_range(0.0, 360.0)) # globe (hero)
			_mx(fixed, m, 6, Vector3(-5.4, 0, -19.38), rj.randf_range(-15.0, 15.0))
			_mx(fixed, m, 111, Vector3(-4.7, 0, -19.45), rj.randf_range(-20.0, 20.0))
			_mx(fixed, m, 124, Vector3(-7.0, 0, -12.0), 90) # projector cart
			_mx(fixed, m, 6, Vector3(-2.6, 0, -11.62), rj.randf_range(-15.0, 15.0))
			_mx(fixed, m, 6, Vector3(3.35, 0, -19.38), rj.randf_range(-15.0, 15.0))
			# 12 two-pupil desks, 3 columns x 4 rows facing west, 1.2 m aisles and 1.3 m outer lanes.
			var cols_b: Array[float] = [-18.5, -16.1, -13.65] # 1.8 m clear inside the corridor door
			var rows_b: Array[float] = [-4.8, -2.9, -1.0, 0.9]
			var empty_seats := {"1:1": true, "8:0": true} # two missing chairs (vacancies)
			for ri in rows_b.size():
				for ci in cols_b.size():
					var dx: float = rows_b[ri] + rj.randf_range(-0.05, 0.05)
					var dz: float = cols_b[ci] + rj.randf_range(-0.06, 0.06)
					var di := ri * cols_b.size() + ci
					_mx(fixed, m, 43, Vector3(dx, 0, dz), 90.0 + rj.randf_range(-2.0, 2.0))
					for side in 2:
						var sz := dz + (-0.3 if side == 0 else 0.3)
						if empty_seats.has("%d:%d" % [di, side]):
							continue
						seat_spots.append(Vector3(dx + rj.randf_range(-0.1, 0.1), 0.75, sz + rj.randf_range(-0.05, 0.05)))
						var cx := dx + 0.75 + rj.randf_range(0.0, 0.08)
						var cyaw := 270.0 + rj.randf_range(-6.0, 6.0)
						var roll := rj.randf()
						var last_row := ri == rows_b.size() - 1
						if roll < 0.34: # pulled out and turned
							cx += rj.randf_range(0.05, 0.15) if last_row else rj.randf_range(0.2, 0.45)
							cyaw += rj.randf_range(12.0, 30.0) * (1.0 if rj.randf() < 0.5 else -1.0)
							sz += -0.04 if side == 0 else 0.04 # turned chairs splay apart
						elif roll > 0.82: # clearly out of place: swung side-on to chat
							cx += 0.1 if last_row else 0.3
							cyaw = (180.0 if side == 0 else 0.0) + rj.randf_range(-25.0, 25.0)
						_mx(fixed, m, school_chair, Vector3(cx, 0, sz + rj.randf_range(-0.04, 0.04)), cyaw)
					# book bags beside 8 desks, one per row in each inner aisle
					var bag_side := 0
					if ci == 0 and ri % 2 == 0:
						bag_side = 1
					elif ci == 1:
						bag_side = -1 if ri % 2 == 1 else 0
						if ri % 2 == 1:
							_mx(fixed, m, book_bag, Vector3(dx + 0.75 + rj.randf_range(-0.05, 0.1), 0, dz + 0.86), rj.randf_range(-12.0, 12.0))
					elif ci == 2 and ri % 2 == 0:
						bag_side = -1
					if bag_side != 0:
						_mx(fixed, m, book_bag, Vector3(dx + 0.75 + rj.randf_range(-0.05, 0.1), 0, dz + 0.86 * bag_side), rj.randf_range(-12.0, 12.0) + (180.0 if rj.randf() < 0.5 else 0.0))
		else:
			# Classroom B (map pass 1.19.0): no longer A's mirror. Teacher's corner at the south end of
			# the board wall, ten desks pushed into five face-to-face groups of four, a reading corner
			# in the sixth slot, a 1.3 m centre aisle (x -1.7..-0.4) and a 1 m+ back lane.
			blocks.append({"r": Vector4(-6.2, -12.8, 0.7, 1.5), "h": 0.76, "color": desk, "mat": "wood"})
			fixed.append([14, Vector3(-7.15, 0, -12.85), 90.0 + rj.randf_range(-30.0, 30.0)]) # teacher chair
			fixed.append([18, Vector3(-6.25, 0.76, -12.55), 270])
			fixed.append([binders, Vector3(-6.2, 0.76, -13.25), 268])
			fixed.append([pencil_cup, Vector3(-6.0, 0.76, -12.2), 0])
			fixed.append([44, Vector3(-7.35, 0, -11.6), rj.randf_range(0.0, 360.0)]) # globe (hero)
			fixed.append([6, Vector3(-5.4, 0, -11.6), rj.randf_range(-15.0, 15.0)])
			fixed.append([111, Vector3(-4.7, 0, -11.55), rj.randf_range(-20.0, 20.0)])
			fixed.append([124, Vector3(-7.0, 0, -18.9), 90]) # projector cart
			fixed.append([6, Vector3(-2.6, 0, -11.62), rj.randf_range(-15.0, 15.0)])
			fixed.append([6, Vector3(3.35, 0, -19.38), rj.randf_range(-15.0, 15.0)])
			for pc: Vector2 in [Vector2(-3.0, -18.5), Vector2(0.9, -18.5), Vector2(-3.0, -15.6), Vector2(0.9, -15.6), Vector2(-3.0, -12.7)]:
				for dside: float in [-1.0, 1.0]: # -1: the west desk, its pupils sit west of it facing east
					var gdx := pc.x + dside * 0.3 + rj.randf_range(-0.03, 0.03)
					fixed.append([43, Vector3(gdx, 0, pc.y + rj.randf_range(-0.04, 0.04)), (90.0 if dside < 0.0 else 270.0) + rj.randf_range(-3.0, 3.0)])
					# chairs never pull out into the centre aisle, and only a little into the back lane
					var pull_max := 0.25
					if (pc.x < -1.0 and dside > 0.0) or (pc.x > -1.0 and dside < 0.0):
						pull_max = 0.0
					elif pc.x > -1.0:
						pull_max = 0.1
					for gsz: float in [-0.3, 0.3]:
						seat_spots.append(Vector3(gdx + rj.randf_range(-0.1, 0.1), 0.75, pc.y + gsz + rj.randf_range(-0.05, 0.05)))
						var gcx := pc.x + dside * 1.05
						var gyaw := (90.0 if dside < 0.0 else 270.0) + rj.randf_range(-6.0, 6.0)
						var groll := rj.randf()
						if groll < 0.3 and pull_max > 0.0: # pulled out and turned
							gcx += dside * rj.randf_range(0.05, pull_max)
							gyaw += rj.randf_range(12.0, 30.0) * (1.0 if rj.randf() < 0.5 else -1.0)
						elif groll > 0.85: # swung side-on to chat
							gyaw = (180.0 if gsz < 0.0 else 0.0) + rj.randf_range(-25.0, 25.0)
						fixed.append([school_chair, Vector3(gcx, 0, pc.y + gsz * 1.05 + rj.randf_range(-0.03, 0.03)), gyaw])
			for gbb: Vector2 in [Vector2(-4.05, -17.6), Vector2(-1.95, -19.4), Vector2(-0.15, -17.6), Vector2(1.95, -19.4),
					Vector2(-4.05, -14.7), Vector2(1.95, -14.7), Vector2(-1.95, -13.6), Vector2(-4.0, -11.75)]:
				fixed.append([book_bag, Vector3(gbb.x, 0, gbb.y), rj.randf_range(-12.0, 12.0) + (180.0 if rj.randf() < 0.5 else 0.0)])
			# reading corner in the empty group slot
			fixed.append([bean_bag, Vector3(0.3, 0, -12.45), 20.0])
			fixed.append([bean_bag, Vector3(1.6, 0, -12.0), -15.0])
			fixed.append([textbooks, Vector3(0.9, 0, -13.4), rj.randf_range(-20.0, 20.0)])
			fixed.append([textbooks, Vector3(1.4, 0.0, -13.1), rj.randf_range(-20.0, 20.0)])
			fixed.append([bottle, Vector3(0.95, 0, -11.6), 0])
			fixed.append([pencil_case, Vector3(0.4, 0, -13.4), rj.randf_range(0.0, 360.0)])
		# Desk-top clutter: 20 small things over 22 seats, leaving two bare places.
		for i in range(seat_spots.size() - 1, 0, -1):
			var j := rj.randi_range(0, i)
			var tmp: Vector3 = seat_spots[i]
			seat_spots[i] = seat_spots[j]
			seat_spots[j] = tmp
		var desk_items: Array = [textbooks, textbooks, textbooks, textbooks, pencil_cup, pencil_cup, pencil_cup,
			pencil_cup, pencil_case, pencil_case, pencil_case, pencil_case, bottle, bottle, bottle, bottle, bottle,
			lunchbox, lunchbox, lunchbox]
		for k in (desk_items.size() if m < 0.0 else desk_items.size() - 2): # B: 18 over 20 seats
			_mx(fixed, m, desk_items[k], seat_spots[k], rj.randf_range(0.0, 360.0))
		_mx(fixed, m, lunchbox, Vector3(-2.1, 0, -14.2 if m > 0.0 else -14.75), rj.randf_range(0.0, 360.0)) # dropped by a bag (out of B's centre aisle)
		# Back wall: two bookshelves, a cabinet with binders, the cubby with bags.
		_mx(fixed, m, 28, Vector3(3.62, 0, -16.65), 270)
		_mx(fixed, m, 28, Vector3(3.62, 0, -15.62), 270)
		_mx(fixed, m, 7, Vector3(3.55, 0, -14.38), 270)
		_mx(fixed, m, binders, Vector3(3.55, 0.9, -14.8), 270.0 + rj.randf_range(-8.0, 8.0))
		_mx(fixed, m, binders, Vector3(3.6, 0.9, -14.5), 270.0 + rj.randf_range(-8.0, 8.0))
		_mx(fixed, m, textbooks, Vector3(3.55, 0.9, -14.06), rj.randf_range(-15.0, 15.0))
		_mx(fixed, m, 28, Vector3(3.62, 0, -13.25), 270)
		blocks.append({"r": Vector4(-8.0 + m * 11.6, -12.0, 0.4, 1.5), "h": 1.0, "color": wood, "mat": "wood"})
		for cb: float in [-12.48, -12.0, -11.52]:
			_mx(fixed, m, book_bag, Vector3(3.6, 1.0, cb), 270.0 + rj.randf_range(-15.0, 15.0))

	# --- Classroom A wing (mirror of the B wing's walls): classroom A, a book store and a
	# supply room off it, a computer lab and a lost property room off corridor A.
	walls.append_array([
		Vector4(-11.1, -11.0, 6.2, 0.4), Vector4(-18.575, -11.0, 5.55, 0.4), Vector4(-23.325, -11.0, 1.35, 0.4),
		Vector4(-13.6, -9.625, 0.4, 2.75), Vector4(-13.6, -5.475, 0.4, 2.95),
		Vector4(-16.4, -9.625, 0.4, 2.75), Vector4(-16.4, -5.475, 0.4, 2.95),
		Vector4(-20.0, -19.325, 0.4, 1.35), Vector4(-20.0, -14.175, 0.4, 6.35),
		Vector4(-22.8, -15.6, 2.4, 0.4),
	])
	doorways.append_array([
		[Vector2(-15.0, -11.0), 1.6, "x"], [Vector2(-22.0, -11.0), 1.3, "x"],
		[Vector2(-13.6, -7.6), 1.3, "z"], [Vector2(-16.4, -7.6), 1.3, "z"],
		[Vector2(-20.0, -18.0), 1.3, "z"], [Vector2(-20.9, -15.6), 1.3, "x"],
	])
	var office_chair := 14
	var monitor := 18
	rj.seed = 61214
	# Computer lab: benches on the south and west walls and a double-sided island.
	blocks.append({"r": Vector4(-20.25, -4.55, 7.1, 0.7), "h": 0.75, "color": Color(0.82, 0.82, 0.8), "mat": "painted"})
	blocks.append({"r": Vector4(-23.5, -7.6, 0.6, 4.4), "h": 0.75, "color": Color(0.82, 0.82, 0.8), "mat": "painted"})
	blocks.append({"r": Vector4(-19.6, -8.9, 3.2, 1.2), "h": 0.75, "color": Color(0.82, 0.82, 0.8), "mat": "painted"})
	for cx3: float in [-22.5, -21.2, -19.9, -18.6]:
		fixed.append([monitor, Vector3(cx3, 0.75, -4.6), 180.0 + rj.randf_range(-6.0, 6.0)])
		fixed.append([office_chair, Vector3(cx3 + rj.randf_range(-0.1, 0.1), 0, -5.4 - rj.randf_range(0.0, 0.3)), rj.randf_range(-35.0, 35.0)])
	fixed.append([16, Vector3(-17.6, 0.75, -4.55), 180]) # printer
	for cz3: float in [-9.0, -7.6, -6.2]:
		fixed.append([monitor, Vector3(-23.5, 0.75, cz3), 90.0 + rj.randf_range(-6.0, 6.0)])
		fixed.append([office_chair, Vector3(-22.75 + rj.randf_range(0.0, 0.15), 0, cz3 + rj.randf_range(-0.08, 0.08)), 270.0 + rj.randf_range(-35.0, 35.0)])
	for ix3: float in [-20.4, -18.8]:
		fixed.append([monitor, Vector3(ix3, 0.75, -9.2), 180.0 + rj.randf_range(-6.0, 6.0)])
		fixed.append([monitor, Vector3(ix3, 0.75, -8.6), rj.randf_range(-6.0, 6.0)])
		fixed.append([office_chair, Vector3(ix3 + rj.randf_range(-0.1, 0.1), 0, -10.05), rj.randf_range(-30.0, 30.0)])
		fixed.append([office_chair, Vector3(ix3 + rj.randf_range(-0.1, 0.1), 0, -7.75), 180.0 + rj.randf_range(-30.0, 30.0)])
	for dfan: Vector3 in [Vector3(-23.45, 0.75, -4.55), Vector3(-23.5, 0.75, -8.3), Vector3(-19.6, 0.75, -8.9)]:
		fixed.append([PropLibrary.id_of("Desk Fan"), dfan, rj.randf_range(0.0, 360.0)])
	for cpc: Vector3 in [Vector3(-19.35, 0.75, -4.45), Vector3(-23.55, 0.75, -6.9), Vector3(-21.0, 0.75, -9.0)]:
		fixed.append([pencil_cup, cpc, 0])
	for cbt: Vector3 in [Vector3(-23.45, 0.75, -5.6), Vector3(-18.3, 0.75, -4.4), Vector3(-20.0, 0.75, -9.25)]:
		fixed.append([bottle, cbt, rj.randf_range(0.0, 360.0)])
	for cbn: Vector3 in [Vector3(-23.5, 0.75, -9.55), Vector3(-18.2, 0.75, -8.85), Vector3(-16.95, 0.75, -4.5)]:
		fixed.append([binders, cbn, rj.randf_range(-15.0, 15.0) + (90.0 if cbn.x < -23.0 else 0.0)])
	fixed.append([59, Vector3(-17.0, 0, -5.55), rj.randf_range(-10.0, 10.0)])
	fixed.append([59, Vector3(-17.0, 0.38, -5.55), rj.randf_range(-25.0, 25.0)])
	fixed.append([59, Vector3(-17.05, 0, -6.15), rj.randf_range(-10.0, 10.0)])
	fixed.append([6, Vector3(-23.4, 0, -10.4), rj.randf_range(-15.0, 15.0)])
	fixed.append([111, Vector3(-17.0, 0, -10.4), rj.randf_range(-15.0, 15.0)])
	fixed.append([15, Vector3(-16.95, 0, -9.6), rj.randf_range(-15.0, 15.0)])

	rj.seed = 61215
	# Lost property: coat racks, sorting baskets, a table of lunchboxes and bottles,
	# bags and boxes along the walls.
	for crx: float in [-12.45, -11.55, -10.65]:
		fixed.append([PropLibrary.id_of("Coat Rack"), Vector3(crx, 0, -10.5), rj.randf_range(-3.0, 3.0)])
	for lbz: float in [-10.3, -9.6, -8.9]:
		fixed.append([PropLibrary.id_of("Laundry Basket"), Vector3(-8.6, 0, lbz), rj.randf_range(-15.0, 15.0)])
	blocks.append({"r": Vector4(-10.8, -7.3, 1.8, 0.9), "h": 0.75, "color": wood, "mat": "wood"})
	for lpt: Array in [[lunchbox, -11.4, -7.5], [lunchbox, -10.3, -7.05], [bottle, -10.9, -7.6], [bottle, -10.05, -7.55],
			[pencil_case, -11.05, -7.0], [pencil_case, -10.55, -7.5], [pencil_case, -11.5, -7.05]]:
		fixed.append([int(lpt[0]), Vector3(float(lpt[1]), 0.75, float(lpt[2])), rj.randf_range(0.0, 360.0)])
	fixed.append([lunchbox, Vector3(-9.6, 0, -9.55), rj.randf_range(0.0, 360.0)])
	fixed.append([bottle, Vector3(-13.1, 0, -6.25), rj.randf_range(0.0, 360.0)])
	fixed.append([37, Vector3(-12.45, 0, -5.55), 0]) # bench for waiting pupils
	fixed.append([PropLibrary.id_of("Umbrella Stand"), Vector3(-13.15, 0, -10.5), 0])
	fixed.append([7, Vector3(-8.48, 0, -7.6), 270]) # cabinet of found valuables
	for cbt2: Array in [[lunchbox, -8.5, -8.0], [bottle, -8.45, -7.55], [pencil_case, -8.5, -7.2]]:
		fixed.append([int(cbt2[0]), Vector3(float(cbt2[1]), 0.9, float(cbt2[2])), rj.randf_range(0.0, 360.0)])
	fixed.append([textbooks, Vector3(-11.15, 0, -5.7), rj.randf_range(-20.0, 20.0)])
	fixed.append([textbooks, Vector3(-11.1, 0.75, -7.35), rj.randf_range(-20.0, 20.0)])
	for lbg: Vector2 in [Vector2(-9.3, -10.35), Vector2(-9.85, -10.4), Vector2(-12.9, -4.65), Vector2(-12.35, -4.6), Vector2(-9.6, -8.3)]:
		fixed.append([book_bag, Vector3(lbg.x, 0, lbg.y), rj.randf_range(-20.0, 20.0)])
	var sports_bag := PropLibrary.id_of("Sports Bag")
	fixed.append([sports_bag, Vector3(-11.55, 0, -4.6), rj.randf_range(-8.0, 8.0)])
	fixed.append([sports_bag, Vector3(-10.8, 0, -4.62), 180.0 + rj.randf_range(-8.0, 8.0)])
	fixed.append([sports_bag, Vector3(-11.2, 0.42, -4.6), rj.randf_range(-15.0, 15.0)])
	fixed.append([47, Vector3(-8.75, 0, -4.75), 8.0])
	fixed.append([47, Vector3(-8.75, 0.6, -4.75), 30.0])
	fixed.append([47, Vector3(-8.8, 0, -5.62), -10.0])
	for bball: Vector2 in [Vector2(-9.45, -6.4), Vector2(-8.8, -6.6), Vector2(-9.4, -7.2)]:
		fixed.append([45, Vector3(bball.x, 0, bball.y), 0.0])

	rj.seed = 61216
	# Book store: shelves on the west and north walls, archive stacks and textbook piles.
	for bsz: float in [-19.3, -18.25, -17.2]:
		fixed.append([28, Vector3(-23.625, 0, bsz), 90])
	for bsx: float in [-22.6, -21.55]:
		fixed.append([28, Vector3(bsx, 0, -19.625), 0])
	# archive stacks in the south-west corner, carton stack against the west shelves
	fixed.append([59, Vector3(-23.45, 0, -16.12), 90.0 + rj.randf_range(-4.0, 4.0)])
	fixed.append([59, Vector3(-23.45, 0.38, -16.12), 90.0 + rj.randf_range(-5.0, 5.0)])
	fixed.append([59, Vector3(-23.45, 0.76, -16.12), 90.0 + rj.randf_range(-6.0, 6.0)])
	fixed.append([59, Vector3(-22.85, 0, -16.08), rj.randf_range(-5.0, 5.0)])
	fixed.append([59, Vector3(-22.85, 0.38, -16.08), rj.randf_range(-6.0, 6.0)])
	fixed.append([47, Vector3(-23.05, 0, -18.7), 4.0])
	fixed.append([47, Vector3(-23.05, 0.6, -18.7), 11.0])
	fixed.append([47, Vector3(-23.05, 0, -17.85), -5.0])
	fixed.append([textbooks, Vector3(-22.85, 0.76, -16.08), rj.randf_range(-20.0, 20.0)])
	fixed.append([textbooks, Vector3(-23.15, 0.6, -17.95), rj.randf_range(-6.0, 6.0)])
	fixed.append([textbooks, Vector3(-23.05, 1.2, -18.7), rj.randf_range(-20.0, 20.0)])
	fixed.append([textbooks, Vector3(-21.9, 0, -19.2), rj.randf_range(-12.0, 12.0)])
	for bbx: float in [-22.25, -22.05]:
		fixed.append([binders, Vector3(bbx, 0, -16.0), rj.randf_range(-6.0, 6.0)])
	fixed.append([binders, Vector3(-22.85, 0.6, -17.65), rj.randf_range(-6.0, 6.0)])

	rj.seed = 61217
	# Supply room (cleaning and paper): a shelf on the west wall, buckets and signs.
	blocks.append({"r": Vector4(-23.5, -13.6, 0.6, 3.2), "h": 1.2, "color": MapBuilder.METAL_SHELF, "mat": "metal"})
	var detergent := PropLibrary.id_of("Detergent Jug")
	var toilet_paper := PropLibrary.id_of("Toilet Paper")
	for dj: float in [-14.85, -14.45, -14.05]:
		fixed.append([detergent, Vector3(-23.5, 1.2, dj), 90.0 + rj.randf_range(-20.0, 20.0)])
	for tpz: float in [-13.2, -12.55]:
		fixed.append([toilet_paper, Vector3(-23.5, 1.2, tpz), rj.randf_range(-10.0, 10.0)])
	for tpz2: float in [-13.4, -12.95]:
		fixed.append([toilet_paper, Vector3(-22.95, 0, tpz2), rj.randf_range(-10.0, 10.0)])
	for pbz: float in [-14.75, -14.35, -13.95]:
		fixed.append([13, Vector3(-22.95, 0, pbz), rj.randf_range(0.0, 360.0)])
	for wfz: float in [-13.95, -13.4, -12.85]:
		fixed.append([PropLibrary.id_of("Wet Floor Sign"), Vector3(-20.5, 0, wfz), 90.0 + rj.randf_range(-4.0, 4.0)])
	var mop_bucket := PropLibrary.id_of("Mop Bucket")
	fixed.append([mop_bucket, Vector3(-20.55, 0, -12.25), rj.randf_range(-10.0, 10.0)])
	fixed.append([mop_bucket, Vector3(-20.6, 0, -11.6), rj.randf_range(-10.0, 10.0)])
	fixed.append([mop_bucket, Vector3(-22.2, 0, -12.75), rj.randf_range(-10.0, 10.0)])
	fixed.append([PropLibrary.id_of("Vacuum"), Vector3(-23.5, 0, -11.6), 90])

	rj.seed = 61218
	# Corridor A: fountain and a few bags, lanes clear (mirror of corridor B).
	fixed.append([fountain, Vector3(-14.05, 0, -6.0), 270])
	fixed.append([book_bag, Vector3(-14.05, 0, -9.2), rj.randf_range(-15.0, 15.0)])
	fixed.append([book_bag, Vector3(-14.05, 0, -8.7), 180.0 + rj.randf_range(-15.0, 15.0)])
	fixed.append([sports_bag, Vector3(-15.85, 0, -6.3), 280.0 + rj.randf_range(-12.0, 12.0)])
	fixed.append([book_bag, Vector3(-15.9, 0, -5.6), rj.randf_range(-12.0, 12.0)])

	rj.seed = 51214 # each room has its own sequence, so edits in one never move another
	# Music room (hero: the upright piano): two arcs of chairs and stands face the piano wall,
	# drums in the south-west corner, guitars on the north wall.
	fixed.append([piano, Vector3(-7.4, 0, -9.6), 90])
	fixed.append([20, Vector3(-6.7, 0, -9.5), rj.randf_range(0.0, 90.0)])
	fixed.append([20, Vector3(-6.7, 0, -5.35), rj.randf_range(0.0, 90.0)])
	fixed.append([20, Vector3(-7.55, 0, -8.4), rj.randf_range(0.0, 90.0)])
	fixed.append([28, Vector3(-7.62, 0, -7.4), 90])
	fixed.append([7, Vector3(-5.0, 0, -4.45), 180])
	fixed.append([textbooks, Vector3(-5.25, 0.9, -4.45), 180.0 + rj.randf_range(-20.0, 20.0)])
	fixed.append([textbooks, Vector3(-7.4, 1.25, -9.95), 90.0 + rj.randf_range(-20.0, 20.0)])
	fixed.append([textbooks, Vector3(-7.4, 0, -6.6), rj.randf_range(0.0, 360.0)])
	for sd: Vector2 in [Vector2(-7.25, -5.0), Vector2(-6.65, -4.72), Vector2(-7.3, -5.7)]:
		fixed.append([snare, Vector3(sd.x, 0, sd.y), rj.randf_range(0.0, 360.0)])
	for gs: float in [-5.5, -4.75, -4.0]:
		fixed.append([guitar_stand, Vector3(gs, 0, -10.45 + rj.randf_range(-0.05, 0.05)), rj.randf_range(-14.0, 14.0)])
	fixed.append([6, Vector3(-2.95, 0, -10.38), rj.randf_range(-15.0, 15.0)])
	for mc: Vector3 in [Vector3(-5.3, -9.75, 285), Vector3(-5.25, -9.05, 285), Vector3(-4.2, -9.8, 290),
			Vector3(-4.15, -9.1, 288), Vector3(-5.3, -6.15, 255), Vector3(-5.25, -5.45, 255),
			Vector3(-4.2, -5.95, 252), Vector3(-4.15, -5.2, 250)]:
		fixed.append([school_chair, Vector3(mc.x + rj.randf_range(-0.08, 0.12), 0, mc.y), mc.z + rj.randf_range(-12.0, 12.0)])
	for ms: Vector2 in [Vector2(-6.15, -9.4), Vector2(-6.1, -8.7), Vector2(-6.05, -6.2), Vector2(-6.05, -5.5)]:
		fixed.append([music_stand, Vector3(ms.x, 0, ms.y), 90.0 + rj.randf_range(-15.0, 15.0)])
	for mb: Vector2 in [Vector2(-3.45, -9.75), Vector2(-3.55, -5.6), Vector2(-3.4, -4.75)]:
		fixed.append([book_bag, Vector3(mb.x, 0, mb.y), rj.randf_range(0.0, 360.0)])
	for mw: Vector2 in [Vector2(-4.7, -9.55), Vector2(-4.65, -5.75), Vector2(-3.45, -8.95), Vector2(-5.75, -4.85)]:
		fixed.append([bottle, Vector3(mw.x, 0, mw.y), rj.randf_range(0.0, 360.0)])

	rj.seed = 51215
	# Library: shelf runs on the south and east walls, a reading table with six chairs, and a
	# soft corner (couch, armchair, bean bags) on the rug. Lane from the corridor door to the
	# science door kept clear along z -8.2..-7.0 and x 5.35..6.65.
	for bi in 5:
		fixed.append([28, Vector3(1.2 + float(bi) * 1.05, 0, -4.375), 180])
	for bz: float in [-6.6, -7.65, -10.3]:
		fixed.append([28, Vector3(7.625, 0, bz), 270])
	fixed.append([10, Vector3(5.3, 0, -6.55), 180]) # couch
	fixed.append([11, Vector3(4.0, 0, -6.72), 0]) # floor lamp
	for bb: Vector2 in [Vector2(1.95, -5.55), Vector2(3.2, -6.05), Vector2(4.4, -5.35)]:
		fixed.append([bean_bag, Vector3(bb.x, 0, bb.y), rj.randf_range(0.0, 360.0)])
	for lb: Vector2 in [Vector2(0.95, -5.6), Vector2(2.75, -4.95), Vector2(1.6, -4.85)]:
		fixed.append([book_bag, Vector3(lb.x, 0, lb.y), rj.randf_range(0.0, 360.0)])
	blocks.append({"r": Vector4(2.9, -9.5, 2.4, 1.0), "h": 0.75, "color": wood, "mat": "wood"})
	for lc: Vector3 in [Vector3(2.3, -10.3, 0), Vector3(3.5, -10.3, 0), Vector3(2.3, -8.65, 180),
			Vector3(3.5, -8.65, 180), Vector3(1.4, -9.5, 90), Vector3(4.4, -9.5, 270)]:
		var pull := rj.randf_range(0.0, 0.12)
		var away := Vector2(-sin(deg_to_rad(lc.z)), -cos(deg_to_rad(lc.z))) * pull
		fixed.append([19, Vector3(lc.x + away.x, 0, lc.y + away.y), lc.z + rj.randf_range(-25.0, 25.0)])
	for lt: Array in [[textbooks, 2.25, -9.7], [textbooks, 3.8, -9.3], [binders, 3.0, -9.75], [binders, 3.35, -9.25],
			[pencil_case, 2.6, -9.25], [pencil_case, 4.0, -9.75], [pencil_case, 1.9, -9.3],
			[bottle, 1.85, -9.75], [bottle, 3.1, -9.2]]:
		fixed.append([int(lt[0]), Vector3(float(lt[1]), 0.75, float(lt[2])), rj.randf_range(-20.0, 20.0) + (90.0 if rj.randf() < 0.5 else 0.0)])
	fixed.append([bottle, Vector3(2.65, 0, -6.8), rj.randf_range(0.0, 360.0)])
	fixed.append([binders, Vector3(6.05, 0, -4.78), 180.0 + rj.randf_range(-15.0, 15.0)])
	fixed.append([textbooks, Vector3(2.2, 0, -6.72), 10.0])
	fixed.append([textbooks, Vector3(1.6, 0, -10.5), 0.0])
	fixed.append([59, Vector3(7.55, 0, -8.45), 270.0 + rj.randf_range(-6.0, 6.0)])
	fixed.append([59, Vector3(7.55, 0.38, -8.45), 270.0 + rj.randf_range(-15.0, 15.0)])
	fixed.append([59, Vector3(7.0, 0, -8.45), rj.randf_range(0.0, 360.0)])
	fixed.append([111, Vector3(7.05, 0, -10.4), rj.randf_range(-10.0, 10.0)]) # paper recycling by the door
	for lp: Vector2 in [Vector2(1.0, -10.4), Vector2(4.95, -10.42), Vector2(1.0, -6.3)]:
		fixed.append([15, Vector3(lp.x, 0, lp.y), rj.randf_range(-15.0, 15.0)])

	rj.seed = 51216
	# Art store (densest room): counter with the sink on the east wall, easels by the window,
	# boxes and paint stacked in front, a cupboard on the south wall.
	blocks.append({"r": Vector4(7.45, -17.75, 0.7, 3.5), "h": 0.9, "color": cream, "mat": "painted"})
	fixed.append([7, Vector3(6.35, 0, -16.05), 180])
	for ae: Vector3 in [Vector3(4.75, -19.35, 4), Vector3(5.6, -19.3, -4), Vector3(6.45, -19.38, 2)]:
		fixed.append([easel, Vector3(ae.x, 0, ae.y), ae.z + rj.randf_range(-2.0, 2.0)])
	for pb: Vector3 in [Vector3(7.45, 0.9, -17.9), Vector3(7.5, 0.9, -17.2), Vector3(7.4, 0.9, -16.55),
			Vector3(5.97, 0.9, -16.05), Vector3(6.75, 0, -16.6)]:
		fixed.append([13, pb, rj.randf_range(0.0, 360.0)])
	for pcup: Vector3 in [Vector3(7.6, 0.9, -18.4), Vector3(7.35, 0.9, -16.2), Vector3(6.82, 0.9, -15.98)]:
		fixed.append([pencil_cup, pcup, rj.randf_range(0.0, 360.0)])
	fixed.append([47, Vector3(6.6, 0, -17.3), 8.0 + rj.randf_range(-3.0, 3.0)])
	fixed.append([47, Vector3(6.6, 0.6, -17.3), 37.0 + rj.randf_range(-4.0, 4.0)])
	fixed.append([47, Vector3(5.75, 0, -17.4), -12.0 + rj.randf_range(-3.0, 3.0)])
	fixed.append([59, Vector3(5.95, 0, -16.55), rj.randf_range(-20.0, 20.0)])
	fixed.append([59, Vector3(5.95, 0.38, -16.55), rj.randf_range(-35.0, 35.0)])
	fixed.append([59, Vector3(6.42, 0.9, -16.07), 180.0 + rj.randf_range(-10.0, 10.0)])

	rj.seed = 51217
	# Science prep: bench on the east wall (microscopes come from MapDressing), stools,
	# a cupboard and mini fridge on the west wall, boxes by the library door.
	blocks.append({"r": Vector4(7.45, -13.9, 0.7, 2.8), "h": 0.92, "color": Color(0.24, 0.26, 0.28), "mat": "painted"})
	for st: float in [-15.0, -14.0, -13.0]:
		fixed.append([20, Vector3(6.7 + rj.randf_range(-0.1, 0.1), 0, st + rj.randf_range(-0.12, 0.12)), rj.randf_range(0.0, 90.0)])
	fixed.append([textbooks, Vector3(7.4, 0.92, -14.5), rj.randf_range(0.0, 360.0)])
	fixed.append([textbooks, Vector3(7.5, 0.92, -13.5), rj.randf_range(0.0, 360.0)])
	fixed.append([binders, Vector3(7.55, 0.92, -12.75), 270.0 + rj.randf_range(-10.0, 10.0)])
	fixed.append([7, Vector3(4.45, 0, -12.6), 90])
	fixed.append([binders, Vector3(4.45, 0.9, -12.95), 90.0 + rj.randf_range(-10.0, 10.0)])
	fixed.append([binders, Vector3(4.5, 0.9, -12.62), 90.0 + rj.randf_range(-10.0, 10.0)])
	fixed.append([textbooks, Vector3(4.45, 0.9, -12.2), rj.randf_range(0.0, 360.0)])
	fixed.append([136, Vector3(4.45, 0, -11.6), 90]) # sample fridge
	fixed.append([6, Vector3(4.55, 0, -13.6), rj.randf_range(-15.0, 15.0)])
	fixed.append([59, Vector3(7.5, 0, -12.0), 270.0 + rj.randf_range(-8.0, 8.0)])
	fixed.append([59, Vector3(7.5, 0.38, -12.0), 270.0 + rj.randf_range(-20.0, 20.0)])
	fixed.append([59, Vector3(7.05, 0, -11.5), rj.randf_range(-10.0, 10.0)])

	rj.seed = 51218
	# Wing corridor: a drinking fountain and a few bags against the walls, lanes clear.
	fixed.append([fountain, Vector3(-1.95, 0, -6.0), 90])
	fixed.append([book_bag, Vector3(-1.95, 0, -9.2), rj.randf_range(-15.0, 15.0)])
	fixed.append([book_bag, Vector3(-1.95, 0, -8.7), 180.0 + rj.randf_range(-15.0, 15.0)])
	fixed.append([PropLibrary.id_of("Sports Bag"), Vector3(-0.15, 0, -6.3), 80.0 + rj.randf_range(-12.0, 12.0)])
	fixed.append([book_bag, Vector3(-0.1, 0, -5.6), rj.randf_range(-12.0, 12.0)])

	# --- Staff suite (map prop rework): the old 16 x 16 m staff room is now the staff room
	# (kitchenette, dining table, sofa group; hunter spawn), a copy room, a meeting room, a
	# resource store and the staff workroom behind the staff corridor.
	walls.append_array([
		Vector4(18.4, -18.925, 0.4, 2.15), Vector4(18.4, -14.7, 0.4, 3.7),
		Vector4(18.4, -9.1, 0.4, 4.9), Vector4(18.4, -4.675, 0.4, 1.35),
		Vector4(10.2, -10.0, 4.4, 0.4), Vector4(16.2, -10.0, 4.4, 0.4),
		Vector4(21.2, -14.4, 5.6, 0.4),
		Vector4(18.975, -8.0, 1.15, 0.4), Vector4(22.425, -8.0, 3.15, 0.4),
	])
	doorways.append_array([
		[Vector2(18.4, -17.2), 1.3, "z"], [Vector2(18.4, -12.2), 1.3, "z"], [Vector2(18.4, -6.0), 1.3, "z"],
		[Vector2(13.2, -10.0), 1.6, "x"], [Vector2(20.2, -8.0), 1.3, "x"],
	])
	var armchair := PropLibrary.id_of("Armchair")
	var filing := PropLibrary.id_of("Filing Cabinet")
	rj.seed = 51226
	# Staff room: kitchenette on the north wall, a six-seat table, the sofa group by the south wall.
	blocks.append({"r": Vector4(15.9, -19.15, 4.6, 0.9), "h": 0.95, "color": cream, "mat": "painted", "top": [53, 12, 46, lunchbox], "n": 4})
	blocks.append({"r": Vector4(11.3, -19.2, 2.4, 0.8), "h": 1.8, "color": Color(0.78, 0.76, 0.7), "mat": "painted", "top": [32, 33], "n": 2})
	blocks.append({"r": Vector4(12.8, -14.6, 2.8, 1.4), "h": 0.75, "color": wood, "mat": "wood", "table": true})
	fixed.append([5, Vector3(9.0, 0, -19.38), 0]) # fridge
	fixed.append([26, Vector3(13.0, 0, -19.25), 0]) # sink
	for sci in 6:
		var side_n := sci < 3
		var scx: float = 11.5 + float(sci % 3) * 1.3 + rj.randf_range(-0.08, 0.08)
		var pull := rj.randf_range(0.0, 0.3)
		var scz: float = (-15.65 - pull) if side_n else (-13.55 + pull)
		var syaw: float = (0.0 if side_n else 180.0) + rj.randf_range(-25.0, 25.0)
		if sci == 4:
			syaw += 55.0 # one chair left swung out
		fixed.append([19, Vector3(scx, 0, scz), syaw])
	for stt: Array in [[46, 11.95, -14.3, 3.0], [46, 13.55, -14.3, -4.0], [46, 12.75, -14.95, 2.0],
			[bottle, 12.6, -14.25, 0.0], [bottle, 13.0, -14.3, 0.0], [bottle, 12.2, -14.95, 0.0],
			[lunchbox, 13.85, -14.95, 90.0], [lunchbox, 11.7, -14.95, 90.0]]:
		fixed.append([int(stt[0]), Vector3(float(stt[1]), 0.75, float(stt[2])), float(stt[3]) + rj.randf_range(-4.0, 4.0)])
	fixed.append([10, Vector3(8.65, 0, -12.4), 90]) # couch on the west wall
	fixed.append([56, Vector3(9.75, 0, -12.4), 90.0 + rj.randf_range(-3.0, 3.0)]) # coffee table
	fixed.append([armchair, Vector3(9.8, 0, -13.85), rj.randf_range(-15.0, 15.0)])
	fixed.append([armchair, Vector3(9.8, 0, -10.95), 180.0 + rj.randf_range(-15.0, 15.0)])
	fixed.append([15, Vector3(9.2, 0, -17.4), 0])
	fixed.append([15, Vector3(17.8, 0, -18.25), 0])
	fixed.append([15, Vector3(8.6, 0, -10.55), 0])
	fixed.append([28, Vector3(14.7, 0, -10.375), 180])
	fixed.append([28, Vector3(15.75, 0, -10.375), 180])
	rj.randf_range(-20.0, 20.0) # (the lunchbox is part of the counter top now: it clipped the coffee maker)
	for ctb: Vector3 in [Vector3(9.75, 0.5, -12.7), Vector3(9.75, 0.5, -12.1), Vector3(15.2, 0, -10.75)]:
		fixed.append([textbooks, ctb, rj.randf_range(-25.0, 25.0)])
	fixed.append([6, Vector3(12.3, 0, -18.45), rj.randf_range(-10.0, 10.0)])
	fixed.append([111, Vector3(11.6, 0, -18.45), rj.randf_range(-10.0, 10.0)])
	fixed.append([8, Vector3(17.85, 0, -10.55), 180]) # water cooler

	rj.seed = 51227
	# Copy room: copier, pigeon-hole shelf, filing cabinets, paper boxes and archive stacks.
	fixed.append([57, Vector3(23.25, 0, -16.9), 270]) # copier
	blocks.append({"r": Vector4(21.0, -19.5, 2.4, 0.6), "h": 1.8, "color": Color(0.62, 0.48, 0.32), "mat": "wood"})
	for cfx: float in [20.0, 20.55, 21.1]:
		fixed.append([filing, Vector3(cfx, 0, -14.9), 180])
		fixed.append([binders, Vector3(cfx + rj.randf_range(-0.08, 0.08), 1.3, -14.95), rj.randf_range(-15.0, 15.0)])
	fixed.append([59, Vector3(23.45, 0, -19.45), rj.randf_range(-8.0, 8.0)])
	fixed.append([59, Vector3(23.45, 0.38, -19.45), rj.randf_range(-20.0, 20.0)])
	fixed.append([59, Vector3(22.8, 0, -19.45), rj.randf_range(-8.0, 8.0)])
	fixed.append([59, Vector3(23.4, 0, -18.85), rj.randf_range(-12.0, 12.0)])
	fixed.append([47, Vector3(19.1, 0, -19.35), 8.0])
	fixed.append([47, Vector3(19.1, 0.6, -19.3), 12.0])
	fixed.append([47, Vector3(19.15, 0, -18.55), -9.0])
	blocks.append({"r": Vector4(20.9, -17.0, 1.6, 0.8), "h": 0.9, "color": Color(0.82, 0.82, 0.8), "mat": "painted"})
	fixed.append([59, Vector3(20.4, 0.9, -17.05), rj.randf_range(-8.0, 8.0)])
	fixed.append([59, Vector3(20.4, 1.28, -17.05), rj.randf_range(-20.0, 20.0)])
	fixed.append([binders, Vector3(21.1, 0.9, -17.15), rj.randf_range(-20.0, 20.0)])
	fixed.append([binders, Vector3(21.45, 0.9, -16.85), rj.randf_range(-20.0, 20.0)])
	fixed.append([pencil_cup, Vector3(21.5, 0.9, -17.25), 0])
	fixed.append([111, Vector3(22.7, 0, -15.0), rj.randf_range(-10.0, 10.0)])
	fixed.append([6, Vector3(23.4, 0, -15.05), rj.randf_range(-10.0, 10.0)])

	rj.seed = 51228
	# Meeting room: a six-seat table, TV on a cabinet, whiteboard on the west wall.
	blocks.append({"r": Vector4(21.6, -11.7, 1.2, 2.6), "h": 0.75, "color": dark_wood, "mat": "wood", "table": true})
	for mci in 6:
		var mwest := mci < 3
		var mz3: float = -12.6 + float(mci % 3) * 0.9 + rj.randf_range(-0.06, 0.06)
		var mpull := rj.randf_range(0.0, 0.25)
		fixed.append([office_chair, Vector3((20.4 - mpull) if mwest else (22.8 + mpull), 0, mz3),
			(90.0 if mwest else 270.0) + rj.randf_range(-30.0, 30.0)])
	for mtt: Array in [[binders, 21.4, -12.4], [binders, 21.85, -11.2], [binders, 21.35, -10.75],
			[bottle, 21.8, -12.1], [bottle, 21.35, -11.6], [bottle, 21.85, -10.6]]:
		fixed.append([int(mtt[0]), Vector3(float(mtt[1]), 0.75, float(mtt[2])), rj.randf_range(0.0, 360.0)])
	fixed.append([7, Vector3(22.6, 0, -8.45), 180])
	fixed.append([27, Vector3(22.6, 0.9, -8.5), 180]) # TV faces the table
	fixed.append([15, Vector3(23.4, 0, -13.8), 0])
	fixed.append([6, Vector3(19.0, 0, -13.85), rj.randf_range(-10.0, 10.0)])

	rj.seed = 51229
	# Resource store: a low metal shelf with paint and books, carton and archive stacks.
	blocks.append({"r": Vector4(21.6, -4.5, 4.2, 0.6), "h": 1.2, "color": MapBuilder.METAL_SHELF, "mat": "metal"})
	for rsx: float in [20.0, 20.45, 20.9]:
		fixed.append([13, Vector3(rsx, 1.2, -4.5), rj.randf_range(0.0, 360.0)])
	for rtx: float in [21.9, 22.5, 23.1]:
		fixed.append([textbooks, Vector3(rtx, 1.2, -4.5), rj.randf_range(-20.0, 20.0)])
	fixed.append([47, Vector3(23.3, 0, -7.2), 6.0])
	fixed.append([47, Vector3(23.3, 0.6, -7.2), 14.0])
	fixed.append([47, Vector3(23.3, 0, -6.4), -9.0])
	fixed.append([47, Vector3(22.5, 0, -7.25), 8.0])
	fixed.append([59, Vector3(21.75, 0, -7.5), rj.randf_range(-8.0, 8.0)])
	fixed.append([59, Vector3(21.75, 0.38, -7.5), rj.randf_range(-20.0, 20.0)])
	fixed.append([59, Vector3(21.75, 0, -6.95), rj.randf_range(-12.0, 12.0)])

	rj.seed = 51230
	# Staff workroom: a four-desk pod, lockers, a marking table, pigeon holes and the printer.
	blocks.append({"r": Vector4(10.4, -6.3, 2.4, 1.2), "h": 0.75, "color": desk, "mat": "wood"})
	for wpx: float in [9.8, 11.0]:
		fixed.append([monitor, Vector3(wpx, 0.75, -6.62), 180.0 + rj.randf_range(-6.0, 6.0)])
		fixed.append([monitor, Vector3(wpx, 0.75, -5.98), rj.randf_range(-6.0, 6.0)])
		fixed.append([office_chair, Vector3(wpx + rj.randf_range(-0.1, 0.1), 0, -7.3 - rj.randf_range(0.0, 0.2)), rj.randf_range(-35.0, 35.0)])
		fixed.append([office_chair, Vector3(wpx + rj.randf_range(-0.1, 0.1), 0, -5.3 + rj.randf_range(0.0, 0.15)), 180.0 + rj.randf_range(-35.0, 35.0)])
	for wdt: Array in [[binders, 9.35, -6.35], [binders, 11.45, -6.25], [pencil_cup, 10.4, -6.6], [pencil_cup, 10.45, -6.0],
			[bottle, 9.3, -5.85], [bottle, 11.5, -6.75], [textbooks, 10.4, -6.3]]:
		fixed.append([int(wdt[0]), Vector3(float(wdt[1]), 0.75, float(wdt[2])), rj.randf_range(-20.0, 20.0)])
	for wlz: float in [-9.45, -8.95, -8.45, -7.95, -7.45, -6.95]:
		fixed.append([42, Vector3(8.45, 0, wlz), 90])
	fixed.append([28, Vector3(8.375, 0, -5.6), 90])
	fixed.append([15, Vector3(8.6, 0, -4.6), 0])
	blocks.append({"r": Vector4(16.0, -9.5, 3.0, 0.5), "h": 1.8, "color": Color(0.62, 0.48, 0.32), "mat": "wood"})
	blocks.append({"r": Vector4(16.0, -7.6, 1.6, 0.9), "h": 0.75, "color": wood, "mat": "wood"})
	fixed.append([19, Vector3(15.5, 0, -8.5), rj.randf_range(-25.0, 25.0)])
	fixed.append([19, Vector3(16.5, 0, -8.55), rj.randf_range(-25.0, 25.0)])
	fixed.append([19, Vector3(17.2, 0, -7.6), 270.0 + rj.randf_range(-25.0, 25.0)])
	for mkt: Array in [[textbooks, 15.55, -7.65], [textbooks, 16.35, -7.4], [binders, 16.55, -7.85], [pencil_case, 15.95, -7.35]]:
		fixed.append([int(mkt[0]), Vector3(float(mkt[1]), 0.75, float(mkt[2])), rj.randf_range(-25.0, 25.0)])
	fixed.append([7, Vector3(16.0, 0, -4.5), 180])
	fixed.append([16, Vector3(16.1, 0.9, -4.5), 180]) # printer
	fixed.append([111, Vector3(14.6, 0, -4.55), rj.randf_range(-10.0, 10.0)])
	fixed.append([6, Vector3(17.15, 0, -4.55), rj.randf_range(-10.0, 10.0)])
	fixed.append([8, Vector3(17.9, 0, -4.55), 180]) # water cooler

	# --- Hallway (map prop rework): the old 8 m hall is now a 3.2 m corridor (z 0.6..3.8); the
	# north strip became toilets, the nurse, the head teacher, a janitor's closet, the school
	# office and the entrance lobby. Corridors A and B and the staff corridor run through it.
	var hall_x: Array = [-24.0, -20.65, -19.35, -16.0, -14.0, -11.65, -10.35, -5.65, -4.35, -2.0,
		0.0, 3.75, 5.05, 9.15, 10.45, 12.0, 14.0, 19.0]
	for hi in range(0, hall_x.size(), 2):
		var hx0: float = hall_x[hi]
		var hx1: float = hall_x[hi + 1]
		walls.append(Vector4((hx0 + hx1) * 0.5, 0.4, hx1 - hx0, 0.4))
	for sx2: float in [-16.4, -13.6, -2.4, 0.4, 8.0, 11.6]:
		walls.append(Vector4(sx2, -1.8, 0.4, 4.0))
	for dx2: float in [-8.0, 14.4, 19.0]: # side walls with a door in the middle
		walls.append(Vector4(dx2, -3.125, 0.4, 1.35))
		walls.append(Vector4(dx2, -0.475, 0.4, 1.35))
	doorways.append_array([
		[Vector2(-20.0, 0.4), 1.3, "x"], [Vector2(-15.0, 0.4), 2.0, "x"], [Vector2(-11.0, 0.4), 1.3, "x"],
		[Vector2(-5.0, 0.4), 1.3, "x"], [Vector2(-1.0, 0.4), 2.0, "x"], [Vector2(4.4, 0.4), 1.3, "x"],
		[Vector2(9.8, 0.4), 1.3, "x"], [Vector2(13.0, 0.4), 2.0, "x"],
		[Vector2(-8.0, -1.8), 1.3, "z"], [Vector2(14.4, -1.8), 1.3, "z"], [Vector2(19.0, -1.8), 1.3, "z"],
	])
	rj.seed = 51219
	# Hallway: locker runs between the doors, fountain, a bin pair, the bench with bags, one
	# wet floor sign by the mop bucket.
	for run: Array in [[-23.5, 0.85, 0.0, 6], [-9.75, 0.85, 0.0, 6],
			[-23.25, 3.55, 180.0, 7], [-10.75, 3.55, 180.0, 6], [6.8, 3.55, 180.0, 6]]:
		for li in int(run[3]):
			fixed.append([42, Vector3(float(run[0]) + float(li) * 0.5, 0, float(run[1])), float(run[2])])
	fixed.append([fountain, Vector3(5.2, 0, 3.5), 180])
	fixed.append([6, Vector3(-3.9, 0, 0.95), rj.randf_range(-5.0, 5.0)])
	fixed.append([111, Vector3(-3.2, 0, 0.95), rj.randf_range(-5.0, 5.0)])
	fixed.append([6, Vector3(-0.35, 0, 3.45), rj.randf_range(-5.0, 5.0)])
	fixed.append([111, Vector3(0.35, 0, 3.45), rj.randf_range(-5.0, 5.0)])
	fixed.append([book_bag, Vector3(-17.1, 0.45, 3.5), rj.randf_range(-25.0, 25.0)])
	fixed.append([book_bag, Vector3(-16.3, 0.45, 3.45), 180.0 + rj.randf_range(-25.0, 25.0)])
	var hall_sports := PropLibrary.id_of("Sports Bag")
	fixed.append([hall_sports, Vector3(-15.0, 0, 3.4), 90.0 + rj.randf_range(-12.0, 12.0)])
	fixed.append([hall_sports, Vector3(-15.65, 0.45, 3.5), rj.randf_range(-20.0, 20.0)])
	fixed.append([hall_sports, Vector3(-18.4, 0, 2.95), rj.randf_range(-30.0, 30.0)])
	fixed.append([6, Vector3(15.3, 0, 0.95), rj.randf_range(-5.0, 5.0)])
	fixed.append([111, Vector3(16.0, 0, 0.95), rj.randf_range(-5.0, 5.0)])
	fixed.append([15, Vector3(-12.0, 0, 0.95), 0])
	for hb: Vector3 in [Vector3(-16.6, 0.45, 3.62), Vector3(-6.4, 0, 1.25), Vector3(8.3, 0, 3.15)]:
		fixed.append([bottle, hb, rj.randf_range(0.0, 360.0)])
	fixed.append([book_bag, Vector3(-21.7, 0, 1.4), rj.randf_range(-35.0, 35.0)])
	fixed.append([book_bag, Vector3(-8.3, 0, 3.0), 180.0 + rj.randf_range(-35.0, 35.0)])
	fixed.append([book_bag, Vector3(7.6, 0, 3.0), 180.0 + rj.randf_range(-35.0, 35.0)])
	fixed.append([PropLibrary.id_of("Mop Bucket"), Vector3(11.0, 0, 0.9), rj.randf_range(-15.0, 15.0)])
	fixed.append([PropLibrary.id_of("Wet Floor Sign"), Vector3(11.65, 0, 1.25), rj.randf_range(-30.0, 30.0)])
	fixed.append([15, Vector3(18.7, 0, 0.95), 0])

	rj.seed = 51220
	# Toilets (girls west, boys east, same layout): four stalls on the north wall, sinks on
	# the east wall with mirrors, spare paper and bins.
	var toilet := PropLibrary.id_of("Toilet")
	var t_sink := PropLibrary.id_of("Sink")
	var t_paper := PropLibrary.id_of("Toilet Paper")
	for ox: float in [0.0, 24.4]:
		for pxw: float in [-22.4, -21.0, -19.6, -18.2]:
			blocks.append({"r": Vector4(pxw + ox, -3.05, 0.06, 1.5), "h": 1.9, "color": Color(0.55, 0.68, 0.72), "mat": "look:stall"})
		for tx2: float in [-23.1, -21.7, -20.3, -18.9]:
			fixed.append([toilet, Vector3(tx2 + ox, 0, -3.42), 0])
			fixed.append([t_paper, Vector3(tx2 + ox + 0.48, 0, -3.62), rj.randf_range(-15.0, 15.0)])
		for sz4: float in [-3.3, -2.5, -1.7]:
			fixed.append([t_sink, Vector3(-16.86 + ox, 0, sz4), 270])
		fixed.append([6, Vector3(-17.0 + ox, 0, -0.55), rj.randf_range(-15.0, 15.0)])
		fixed.append([6, Vector3(-23.45 + ox, 0, -0.2), rj.randf_range(-15.0, 15.0)])
		fixed.append([t_paper, Vector3(-23.5 + ox, 0, -1.0), rj.randf_range(-20.0, 20.0)])

	rj.seed = 51221
	# Nurse: a bed on the west wall, desk with a monitor, a fridge for medicine, waiting chairs.
	fixed.append([PropLibrary.id_of("Bed"), Vector3(-12.6, 0, -2.75), 90])
	blocks.append({"r": Vector4(-9.6, -3.45, 1.4, 0.7), "h": 0.76, "color": desk, "mat": "wood"})
	fixed.append([office_chair, Vector3(-9.6 + rj.randf_range(-0.1, 0.1), 0, -2.75), 180.0 + rj.randf_range(-30.0, 30.0)])
	fixed.append([monitor, Vector3(-9.6, 0.76, -3.6), rj.randf_range(-6.0, 6.0)])
	fixed.append([binders, Vector3(-10.1, 0.76, -3.5), rj.randf_range(-15.0, 15.0)])
	fixed.append([binders, Vector3(-9.1, 0.76, -3.35), rj.randf_range(-15.0, 15.0)])
	fixed.append([binders, Vector3(-11.35, 0.86, -3.35), 90.0 + rj.randf_range(-10.0, 10.0)])
	fixed.append([136, Vector3(-11.35, 0, -3.5), 0])
	fixed.append([bottle, Vector3(-11.4, 0.86, -3.65), rj.randf_range(0.0, 360.0)])
	fixed.append([bottle, Vector3(-8.95, 0.76, -3.6), rj.randf_range(0.0, 360.0)])
	fixed.append([bottle, Vector3(-10.2, 0.76, -3.2), rj.randf_range(0.0, 360.0)])
	var n_basket := PropLibrary.id_of("Laundry Basket")
	fixed.append([n_basket, Vector3(-13.05, 0, -1.25), rj.randf_range(-15.0, 15.0)])
	fixed.append([n_basket, Vector3(-13.05, 0.48, -1.25), rj.randf_range(-25.0, 25.0)])
	fixed.append([n_basket, Vector3(-12.45, 0, -1.3), rj.randf_range(-15.0, 15.0)])
	fixed.append([school_chair, Vector3(-12.75, 0, -0.15), 180.0 + rj.randf_range(-15.0, 15.0)])
	fixed.append([school_chair, Vector3(-12.15, 0, -0.12), 180.0 + rj.randf_range(-15.0, 15.0)])
	fixed.append([school_chair, Vector3(-9.55, 0, -0.15), 180.0 + rj.randf_range(-25.0, 25.0)])
	fixed.append([6, Vector3(-8.6, 0, -0.2), rj.randf_range(-5.0, 5.0)])

	rj.seed = 51222
	# Head teacher: desk facing the door, two visitor chairs, shelves and filing cabinets.
	blocks.append({"r": Vector4(-5.2, -2.45, 1.6, 0.75), "h": 0.76, "color": dark_wood, "mat": "wood"})
	fixed.append([office_chair, Vector3(-5.2, 0, -3.35), rj.randf_range(-10.0, 10.0)])
	fixed.append([monitor, Vector3(-5.6, 0.76, -2.6), rj.randf_range(-6.0, 6.0)])
	fixed.append([PropLibrary.id_of("Desk Fan"), Vector3(-4.65, 0.76, -2.6), rj.randf_range(-30.0, 30.0)])
	fixed.append([binders, Vector3(-4.6, 0.76, -2.25), rj.randf_range(-15.0, 15.0)])
	fixed.append([pencil_cup, Vector3(-5.9, 0.76, -2.25), 0])
	fixed.append([19, Vector3(-5.75, 0, -1.6), 180.0 + rj.randf_range(-15.0, 15.0)])
	fixed.append([19, Vector3(-4.65, 0, -1.65), 180.0 + rj.randf_range(-15.0, 15.0)])
	fixed.append([19, Vector3(-6.9, 0, -0.2), rj.randf_range(-20.0, 20.0)])
	for hsz: float in [-3.3, -2.3, -1.3]:
		fixed.append([28, Vector3(-2.775, 0, hsz), 270])
	fixed.append([filing, Vector3(-7.45, 0, -3.5), 0])
	fixed.append([filing, Vector3(-6.9, 0, -3.5), 0])
	fixed.append([filing, Vector3(-6.35, 0, -3.5), 0])
	fixed.append([binders, Vector3(-6.35, 1.3, -3.45), rj.randf_range(-15.0, 15.0)])
	fixed.append([binders, Vector3(-7.45, 1.3, -3.5), rj.randf_range(-15.0, 15.0)])
	fixed.append([binders, Vector3(-6.9, 1.3, -3.55), rj.randf_range(-15.0, 15.0)])
	fixed.append([59, Vector3(-3.2, 0, -0.15), rj.randf_range(-8.0, 8.0)])
	fixed.append([59, Vector3(-3.2, 0.38, -0.15), rj.randf_range(-20.0, 20.0)])
	fixed.append([59, Vector3(-3.75, 0, -0.1), rj.randf_range(-12.0, 12.0)])
	fixed.append([15, Vector3(-7.5, 0, -0.75), 0])

	rj.seed = 51223
	# Janitor's closet: stocked shelf, buckets, signs, a vacuum and spare paper.
	blocks.append({"r": Vector4(8.5, -2.2, 0.6, 2.8), "h": 1.2, "color": MapBuilder.METAL_SHELF, "mat": "metal"})
	for jd: float in [-3.25, -2.85, -2.45]:
		fixed.append([PropLibrary.id_of("Detergent Jug"), Vector3(8.5, 1.2, jd), 90.0 + rj.randf_range(-20.0, 20.0)])
	for jt: float in [-1.75, -1.2]:
		fixed.append([t_paper, Vector3(8.5, 1.2, jt), rj.randf_range(-10.0, 10.0)])
	fixed.append([PropLibrary.id_of("Mop Bucket"), Vector3(10.95, 0, -3.45), rj.randf_range(-15.0, 15.0)])
	fixed.append([PropLibrary.id_of("Mop Bucket"), Vector3(10.95, 0, -2.85), rj.randf_range(-15.0, 15.0)])
	fixed.append([PropLibrary.id_of("Mop Bucket"), Vector3(10.4, 0, -3.45), rj.randf_range(-10.0, 10.0)])
	for jw: float in [-2.1, -1.55, -1.0]:
		fixed.append([PropLibrary.id_of("Wet Floor Sign"), Vector3(11.1, 0, jw), 90.0 + rj.randf_range(-5.0, 5.0)])
	fixed.append([PropLibrary.id_of("Vacuum"), Vector3(9.6, 0, -3.5), 0])
	fixed.append([t_paper, Vector3(8.55, 0, -0.35), rj.randf_range(-10.0, 10.0)])
	fixed.append([t_paper, Vector3(8.55, 0.45, -0.35), rj.randf_range(-20.0, 20.0)])

	rj.seed = 51224
	# School office: desk on the north wall, filing cabinets, a printer on a cabinet, archive stack.
	blocks.append({"r": Vector4(16.7, -3.45, 1.6, 0.7), "h": 0.76, "color": desk, "mat": "wood"})
	fixed.append([office_chair, Vector3(16.7 + rj.randf_range(-0.1, 0.1), 0, -2.65), 180.0 + rj.randf_range(-20.0, 20.0)])
	fixed.append([monitor, Vector3(16.4, 0.76, -3.6), rj.randf_range(-6.0, 6.0)])
	fixed.append([pencil_cup, Vector3(17.2, 0.76, -3.35), 0])
	fixed.append([binders, Vector3(17.25, 0.76, -3.65), rj.randf_range(-15.0, 15.0)])
	for fx2: float in [15.15, 15.7, 16.25]:
		fixed.append([filing, Vector3(fx2, 0, -0.1), 180])
	fixed.append([7, Vector3(18.1, 0, -0.05), 180])
	fixed.append([16, Vector3(18.25, 0.9, -0.1), 180])
	fixed.append([binders, Vector3(17.7, 0.9, -0.05), rj.randf_range(-15.0, 15.0)])
	fixed.append([binders, Vector3(15.7, 1.3, -0.1), rj.randf_range(-15.0, 15.0)])
	fixed.append([59, Vector3(18.4, 0, -3.5), rj.randf_range(-8.0, 8.0)])
	fixed.append([59, Vector3(18.4, 0.38, -3.5), rj.randf_range(-20.0, 20.0)])
	fixed.append([59, Vector3(18.4, 0, -2.95), rj.randf_range(-12.0, 12.0)])
	fixed.append([15, Vector3(14.95, 0, -3.5), 0])

	rj.seed = 51225
	# Entrance lobby: bench and trophy cabinet on the north wall, plants and an umbrella stand.
	fixed.append([37, Vector3(21.0, 0, -3.45), 0])
	fixed.append([trophy_case, Vector3(22.95, 0, -3.55), 0])
	fixed.append([15, Vector3(19.6, 0, -3.5), 0])
	fixed.append([PropLibrary.id_of("Umbrella Stand"), Vector3(23.55, 0, -2.65), 90])
	fixed.append([book_bag, Vector3(20.35, 0, -2.9), rj.randf_range(-25.0, 25.0)])
	fixed.append([15, Vector3(23.45, 0, 3.45), 0])
	fixed.append([15, Vector3(22.75, 0, 3.45), 0])
	fixed.append([book_bag, Vector3(20.0, 0.45, 3.5), rj.randf_range(-25.0, 25.0)])
	fixed.append([book_bag, Vector3(20.9, 0.45, 3.45), 180.0 + rj.randf_range(-25.0, 25.0)])

	# --- Cafeteria (map prop rework): a kitchen and pantry behind the serving counter (x -18),
	# then the dining hall: two rows of four long tables with chairs and lunch, two small stool
	# tables, vending pair, bin station and water by the east wall.
	walls.append_array([
		Vector4(-18.0, 5.0, 0.4, 2.0), Vector4(-18.0, 12.175, 0.4, 0.35),
		Vector4(-18.0, 15.25, 0.4, 3.2), Vector4(-18.0, 19.075, 0.4, 1.85),
		Vector4(-22.025, 14.6, 3.95, 0.4), Vector4(-18.575, 14.6, 0.35, 0.4),
	])
	doorways.append_array([
		[Vector2(-18.0, 13.0), 1.3, "z"], [Vector2(-18.0, 17.5), 1.3, "z"], [Vector2(-19.4, 14.6), 1.3, "x"],
	])
	rj.seed = 51231
	blocks.append({"r": Vector4(-18.0, 9.0, 0.8, 6.0), "h": 0.95, "color": Color(0.62, 0.65, 0.66), "mat": "metal"})
	for tbz: float in [7.6, 8.9, 10.2]: # trays placed, not scattered: a random one kept landing on a juice
		fixed.append([46, Vector3(-18.0, 0.95, tbz), 90.0 + rj.randf_range(-10.0, 10.0)])
	for jbz: float in [6.3, 6.85]: # at the counter's south end (MapDressing adds one at 11.5)
		fixed.append([PropLibrary.id_of("Juice Bottles"), Vector3(-18.0, 0.95, jbz), 90.0 + rj.randf_range(-10.0, 10.0)])
	# Kitchen: counter and stoves, an island, fridge and freezer, milk crates by the hatch.
	blocks.append({"r": Vector4(-23.45, 9.0, 0.7, 6.0), "h": 0.95, "color": Color(0.62, 0.65, 0.66), "mat": "metal", "top": [12, 53, 46], "n": 3})
	blocks.append({"r": Vector4(-20.9, 9.0, 1.0, 3.0), "h": 0.95, "color": Color(0.62, 0.65, 0.66), "mat": "metal", "top": [46], "n": 3})
	var stove := PropLibrary.id_of("Stove")
	fixed.append([stove, Vector3(-22.6, 0, 4.56), 0])
	fixed.append([stove, Vector3(-21.75, 0, 4.56), 0])
	fixed.append([stove, Vector3(-20.9, 0, 4.56), 0])
	fixed.append([6, Vector3(-23.4, 0, 12.4), rj.randf_range(-10.0, 10.0)])
	fixed.append([5, Vector3(-23.35, 0, 13.93), 90]) # fridge
	fixed.append([35, Vector3(-22.15, 0, 13.95), 180]) # freezer
	var milk := PropLibrary.id_of("Milk Crates")
	for mkx: float in [-18.6, -19.2, -19.8]:
		fixed.append([milk, Vector3(mkx, 0, 4.5), rj.randf_range(-8.0, 8.0)])
	fixed.append([6, Vector3(-20.6, 0, 13.95), rj.randf_range(-10.0, 10.0)])
	fixed.append([6, Vector3(-23.4, 0, 5.3), rj.randf_range(-10.0, 10.0)])
	fixed.append([PropLibrary.id_of("Mop Bucket"), Vector3(-19.4, 0, 5.25), rj.randf_range(-15.0, 15.0)])
	# Pantry: stocked shelves (food belongs here), water packs and cartons.
	blocks.append({"r": Vector4(-23.45, 17.3, 0.7, 4.6), "h": 1.2, "color": MapBuilder.METAL_SHELF, "mat": "metal", "top": [32, 33], "n": 5})
	blocks.append({"r": Vector4(-21.4, 19.45, 3.4, 0.7), "h": 1.2, "color": MapBuilder.METAL_SHELF, "mat": "metal", "top": [32, 33], "n": 4})
	var water_pack := PropLibrary.id_of("Water Pack")
	fixed.append([water_pack, Vector3(-20.7, 0, 18.05), rj.randf_range(-15.0, 15.0)])
	fixed.append([water_pack, Vector3(-21.2, 0.37, 18.0), rj.randf_range(-20.0, 20.0)])
	fixed.append([47, Vector3(-22.4, 0, 15.5), 7.0])
	fixed.append([47, Vector3(-22.4, 0.6, 15.5), 26.0])
	fixed.append([47, Vector3(-21.6, 0, 15.45), -12.0])

	rj.seed = 51232
	# Dining hall: tables run north-south, chairs on both long sides, a few seats empty or
	# pulled out, lunch on the tables.
	var lunch_items: Array = [46, 46, bottle, lunchbox, 46, bottle, pencil_case, lunchbox]
	var caf_seat := 0
	for tcol: float in [-15.0, -8.0]:
		for tz: float in [6.9, 10.0, 13.1, 16.2]:
			blocks.append({"r": Vector4(tcol, tz, 0.9, 2.4), "h": 0.76, "color": Color(0.72, 0.6, 0.42), "mat": "wood", "table": true})
			for side in 2:
				for k in 3:
					caf_seat += 1
					if caf_seat % 7 == 3:
						continue # an empty place
					var cx3: float = tcol + (-0.78 if side == 0 else 0.78)
					var pulled := rj.randf() < 0.3
					var cpull := rj.randf_range(0.15, 0.4) if pulled else rj.randf_range(0.0, 0.06)
					cx3 += -cpull if side == 0 else cpull
					var cyaw: float = (90.0 if side == 0 else 270.0) + (rj.randf_range(-30.0, 30.0) if pulled else rj.randf_range(-6.0, 6.0))
					fixed.append([school_chair, Vector3(cx3, 0, tz - 0.8 + float(k) * 0.8 + rj.randf_range(-0.05, 0.05)), cyaw])
			var n_items := 2 + (caf_seat % 3)
			for it in n_items:
				var iz: float = tz - 0.85 + float(it) * (1.7 / float(maxi(1, n_items - 1)))
				var ix: float = tcol + (-0.18 if it % 2 == 0 else 0.18)
				fixed.append([lunch_items[(caf_seat + it * 3) % lunch_items.size()], Vector3(ix, 0.76, iz), rj.randf_range(-20.0, 20.0)])
	# Two stool tables by the east wall.
	var stool := PropLibrary.id_of("Stool")
	for stz: float in [9.4, 15.5]: # 2 m+ off pair 2's hunter point (map pass 1.19.0)
		blocks.append({"r": Vector4(-4.4, stz, 1.1, 1.1), "h": 0.76, "color": Color(0.72, 0.6, 0.42), "mat": "wood", "table": true})
		for so: Vector2 in [Vector2(-0.92, 0), Vector2(0.92, 0), Vector2(0, -0.92), Vector2(0, 0.92)]:
			fixed.append([stool, Vector3(-4.4 + so.x + rj.randf_range(-0.04, 0.04), 0, stz + so.y + rj.randf_range(-0.04, 0.04)), rj.randf_range(0.0, 90.0)])
		fixed.append([46, Vector3(-4.55, 0.76, stz + 0.1), rj.randf_range(-25.0, 25.0)])
		fixed.append([bottle, Vector3(-4.15, 0.76, stz - 0.25), 0])
	# East wall: vending pair, water, bin station of three, plants.
	fixed.append([55, Vector3(-1.62, 0, 6.6), 270])
	fixed.append([55, Vector3(-1.62, 0, 7.75), 270])
	fixed.append([8, Vector3(-1.45, 0, 9.3), 270]) # water cooler
	fixed.append([6, Vector3(-1.55, 0, 10.4), rj.randf_range(-6.0, 6.0)])
	fixed.append([111, Vector3(-1.55, 0, 11.05), rj.randf_range(-6.0, 6.0)])
	fixed.append([6, Vector3(-1.55, 0, 11.7), rj.randf_range(-6.0, 6.0)])
	fixed.append([15, Vector3(-1.55, 0, 19.4), 0])
	fixed.append([15, Vector3(-1.55, 0, 4.6), 0])
	fixed.append([15, Vector3(-17.2, 0, 19.4), 0])
	for cbg: Vector3 in [Vector3(-8.0, 0, 11.55), Vector3(-15.0, 0, 14.65), Vector3(-8.0, 0, 8.45)]:
		fixed.append([book_bag, cbg, rj.randf_range(-12.0, 12.0) + (180.0 if cbg.z > 12.0 else 0.0)])

	# --- Gym (map prop rework): the court keeps its height but ends at x 19, where a PE store
	# and a changing room now stand. Bench row with kit bags and water on the north wall, the
	# equipment corner by the store door, loose balls and mats round the open court.
	walls.append_array([
		Vector4(19.0, 5.1, 0.4, 2.2), Vector4(19.0, 10.325, 0.4, 5.05), Vector4(19.0, 17.075, 0.4, 5.85),
		Vector4(21.5, 10.4, 4.6, 0.4),
	])
	doorways.append_array([[Vector2(19.0, 7.0), 1.6, "z"], [Vector2(19.0, 13.5), 1.3, "z"]])
	var g_sports := PropLibrary.id_of("Sports Bag")
	blocks.append({"r": Vector4(9.0, 18.0, 19.6, 1.2), "h": 0.6, "color": Color(0.62, 0.45, 0.28), "mat": "wood", "top": [45, g_sports], "n": 2})
	blocks.append({"r": Vector4(9.0, 19.1, 19.6, 1.0), "h": 1.2, "color": Color(0.55, 0.4, 0.25), "mat": "wood", "top": [45, g_sports, bottle], "n": 3})
	hoops = [
		[Vector3(18.72, 2.75, 10.0), 270.0],
		[Vector3(-0.72, 2.75, 10.0), 90.0],
		[Vector3(10.0, 2.75, 20.55), 0.0], # outdoor hoop on the cafeteria/gym yard wall
	]
	rj.seed = 51233
	for gbx: float in [6.3, 8.3, 10.3]:
		fixed.append([37, Vector3(gbx, 0, 4.55), rj.randf_range(-3.0, 3.0)])
	for gsb: Array in [[5.7, 5.2, 20.0], [7.1, 5.15, -15.0], [9.0, 5.25, 30.0], [10.9, 5.2, -5.0], [11.7, 4.55, 90.0]]:
		fixed.append([g_sports, Vector3(float(gsb[0]), 0, float(gsb[1])), float(gsb[2]) + rj.randf_range(-8.0, 8.0)])
	var g_water := PropLibrary.id_of("Water Pack")
	fixed.append([g_water, Vector3(12.2, 0, 4.45), rj.randf_range(-12.0, 12.0)])
	fixed.append([g_water, Vector3(12.65, 0, 4.45), rj.randf_range(-12.0, 12.0)])
	fixed.append([g_water, Vector3(12.4, 0.37, 4.45), rj.randf_range(-25.0, 25.0)])
	for gbt: Vector2 in [Vector2(6.0, 5.6), Vector2(8.8, 5.65), Vector2(10.2, 5.7)]:
		fixed.append([bottle, Vector3(gbt.x, 0, gbt.y), 0])
	for ghx: float in [13.6, 14.6, 15.6, 16.6]:
		fixed.append([hurdle, Vector3(ghx, 0, 4.7), rj.randf_range(-3.0, 3.0)])
	var ball_cart := PropLibrary.id_of("Ball Cart")
	fixed.append([ball_cart, Vector3(14.1, 0, 5.65), rj.randf_range(-6.0, 6.0)])
	fixed.append([ball_cart, Vector3(15.4, 0, 5.7), rj.randf_range(-6.0, 6.0)])
	for gcn: Vector2 in [Vector2(17.3, 4.55), Vector2(17.9, 4.55), Vector2(17.3, 5.15), Vector2(17.9, 5.15)]:
		fixed.append([3, Vector3(gcn.x, 0, gcn.y), 0.0])
	for gball: Vector2 in [Vector2(2.2, 16.7), Vector2(2.8, 16.95), Vector2(12.6, 16.75), Vector2(17.6, 8.7),
			Vector2(16.9, 9.1), Vector2(9.0, 11.0)]:
		fixed.append([45, Vector3(gball.x, 0, gball.y), 0.0])
	fixed.append([gym_mat, Vector3(-0.45, 0, 12.8), 90])
	fixed.append([gym_mat, Vector3(-0.45, 0, 14.2), 90])
	fixed.append([gym_mat, Vector3(-0.45, 0.55, 14.2), 90.0 + rj.randf_range(-4.0, 4.0)])
	fixed.append([6, Vector3(0.0, 0, 4.6), rj.randf_range(-6.0, 6.0)])
	fixed.append([111, Vector3(0.65, 0, 4.6), rj.randf_range(-6.0, 6.0)])
	fixed.append([6, Vector3(18.35, 0, 16.6), rj.randf_range(-6.0, 6.0)])

	rj.seed = 51234
	# PE store: rolled mats stacked five high-and-wide, ball carts, cones and a ball pile.
	for gm: Vector3 in [Vector3(22.9, 0, 4.55), Vector3(22.9, 0.55, 4.55), Vector3(22.9, 0, 5.12),
			Vector3(22.9, 0.55, 5.12), Vector3(22.9, 1.1, 4.84)]:
		fixed.append([gym_mat, gm, rj.randf_range(-3.0, 3.0)])
	fixed.append([ball_cart, Vector3(20.9, 0, 4.65), rj.randf_range(-4.0, 4.0)])
	fixed.append([ball_cart, Vector3(23.3, 0, 7.2), 90.0 + rj.randf_range(-4.0, 4.0)])
	for scn: Vector2 in [Vector2(20.1, 9.65), Vector2(20.7, 9.65), Vector2(21.3, 9.65), Vector2(20.7, 9.05)]:
		fixed.append([3, Vector3(scn.x, 0, scn.y), 0.0])
	for sbl: Vector2 in [Vector2(22.4, 9.6), Vector2(22.95, 9.7), Vector2(22.65, 9.1)]:
		fixed.append([45, Vector3(sbl.x, 0, sbl.y), 0.0])

	rj.seed = 51235
	# Changing room: locker runs, two benches, kit bags, towel baskets and bottles.
	for clz in 8:
		fixed.append([42, Vector3(23.55, 0, 11.1 + float(clz) * 0.5), 270])
	for clx in 6:
		fixed.append([42, Vector3(20.0 + float(clx) * 0.5, 0, 19.55), 180])
	fixed.append([37, Vector3(21.6, 0, 12.9), 90.0 + rj.randf_range(-3.0, 3.0)])
	fixed.append([37, Vector3(21.6, 0, 16.6), 90.0 + rj.randf_range(-3.0, 3.0)])
	for csb: Vector2 in [Vector2(20.95, 12.4), Vector2(22.3, 16.0), Vector2(20.95, 17.65)]:
		fixed.append([g_sports, Vector3(csb.x, 0, csb.y), rj.randf_range(0.0, 360.0)])
	fixed.append([PropLibrary.id_of("Laundry Basket"), Vector3(19.55, 0, 18.6), rj.randf_range(-15.0, 15.0)])
	fixed.append([PropLibrary.id_of("Laundry Basket"), Vector3(19.55, 0, 17.95), rj.randf_range(-15.0, 15.0)])
	for cbt2: Vector2 in [Vector2(22.2, 13.3), Vector2(20.95, 16.9), Vector2(22.3, 17.4)]:
		fixed.append([bottle, Vector3(cbt2.x, 0, cbt2.y), 0])
	fixed.append([6, Vector3(19.6, 0, 11.0), rj.randf_range(-6.0, 6.0)])

	# --- School yard: benches and picnic tables along the strips, planters against
	# the building, a bike rack by the entrance and two blocky trees in the south lawn.
	trees = [
		[Vector3(-18.0, 0, 24.0), 5.2], [Vector3(18.0, 0, 24.0), 5.2],
		[Vector3(-18.0, 0, -24.0), 5.0], [Vector3(18.0, 0, -24.0), 5.0],
		[Vector3(-26.4, 0, 24.6), 6.4], [Vector3(26.4, 0, 24.6), 6.0],
		[Vector3(-26.5, 0, 12.0), 5.6], [Vector3(-26.5, 0, -2.0), 5.4],
		[Vector3(26.5, 0, -21.0), 5.2], [Vector3(0.0, 0, 26.4), 6.0],
		# trees close enough to the building to fill the classroom window views
		[Vector3(-22.0, 0, -23.6), 5.8], [Vector3(-9.5, 0, -23.4), 5.4],
		[Vector3(5.5, 0, -23.4), 5.6], [Vector3(20.0, 0, -23.2), 5.9],
		[Vector3(-12.8, 0, 25.6), 5.4], [Vector3(4.2, 0, 26.0), 5.5],
		[Vector3(16.2, 0, 25.4), 5.2], [Vector3(-26.5, 0, -17.0), 5.6],
		[Vector3(-26.5, 0, -8.5), 5.4], [Vector3(26.6, 0, -17.0), 5.8],
		# beyond the yard wall: canopies and distant trees show over the boundary
		[Vector3(32.0, 0, 26.0), 8.4], [Vector3(-32.0, 0, 25.0), 7.8],
		[Vector3(34.0, 0, -8.0), 8.8], [Vector3(-33.0, 0, 6.0), 8.0],
		[Vector3(0.0, 0, 38.0), 9.5], [Vector3(-18.0, 0, 39.0), 8.6],
		[Vector3(22.0, 0, -37.0), 9.0], [Vector3(-8.0, 0, -38.0), 8.2],
		[Vector3(31.0, 0, 10.0), 12.0], [Vector3(31.5, 0, -31.0), 11.0],
	]
	fixed.append([37, Vector3(26.2, 0, -7.0), 270])
	fixed.append([37, Vector3(26.2, 0, 7.0), 270])
	fixed.append([39, Vector3(-8.0, 0, 24.5), 0])
	fixed.append([39, Vector3(8.0, 0, 24.5), 0])
	fixed.append([46, Vector3(-8.32, 0.79, 24.5), 0])
	fixed.append([46, Vector3(7.68, 0.79, 24.5), 0])
	fixed.append([PropLibrary.id_of("Planter Box"), Vector3(-18.0, 0, 20.7), 0])
	fixed.append([PropLibrary.id_of("Planter Box"), Vector3(-2.0, 0, 20.7), 0])
	fixed.append([PropLibrary.id_of("Planter Box"), Vector3(14.0, 0, 20.7), 0])
	fixed.append([PropLibrary.id_of("Flower Pot"), Vector3(25.4, 0, -4.8), 0])
	fixed.append([PropLibrary.id_of("Flower Pot"), Vector3(25.4, 0, 4.8), 0])
	fixed.append([6, Vector3(26.4, 0, -11.0), 0])
	fixed.append([bike_rack, Vector3(26.3, 0, 9.4), 90])
	# Yard activity zones (map prop rework, reference 3.6): each is a cluster round its own
	# anchor, with bench + bin groups along the strips between them. Replaces the random scatter.
	rj.seed = 51236
	var y_bench := 37
	var y_pot := PropLibrary.id_of("Flower Pot")
	var y_planter := PropLibrary.id_of("Planter Box")
	var y_bike := PropLibrary.id_of("Bicycle")
	var y_sports := PropLibrary.id_of("Sports Bag")
	# North-west picnic spot: two tables, cooler, bin pair.
	for ypt: Vector2 in [Vector2(-24.9, -26.5), Vector2(-25.3, -21.3)]: # apart: pair 0's hunter point was between
		fixed.append([39, Vector3(ypt.x, 0, ypt.y), 0])
		fixed.append([46, Vector3(ypt.x - 0.4, 0.79, ypt.y + rj.randf_range(-0.2, 0.2)), rj.randf_range(-20.0, 20.0)])
		fixed.append([bottle, Vector3(ypt.x + 0.35, 0.79, ypt.y + 0.15), 0])
		fixed.append([lunchbox, Vector3(ypt.x + 0.1, 0.79, ypt.y - 0.25), rj.randf_range(-30.0, 30.0)])
	fixed.append([PropLibrary.id_of("Cooler"), Vector3(-26.85, 0, -27.2), 90.0 + rj.randf_range(-10.0, 10.0)])
	fixed.append([6, Vector3(-26.95, 0, -20.75), 0])
	fixed.append([111, Vector3(-26.95, 0, -21.6), 0])
	fixed.append([111, Vector3(-26.95, 0, -20.3), 0]) # its own pair, so no automatic twin lands on pair 0's point
	# North strip: bench + bin groups alternating sides, bike parking in the middle.
	fixed.append([y_bench, Vector3(-14.5, 0, -26.95), 0])
	fixed.append([6, Vector3(-13.25, 0, -27.0), rj.randf_range(-8.0, 8.0)])
	fixed.append([book_bag, Vector3(-15.75, 0, -27.0), rj.randf_range(-30.0, 30.0)])
	fixed.append([y_bench, Vector3(-6.0, 0, -20.85), 180])
	fixed.append([111, Vector3(-4.75, 0, -20.8), rj.randf_range(-8.0, 8.0)])
	for ybr: float in [-1.6, 0.2, 2.0]:
		fixed.append([bike_rack, Vector3(ybr, 0, -27.1), 0])
	for ybk: Array in [[-2.1, 0.0], [-1.15, 4.0], [0.6, -5.0], [2.45, 3.0]]:
		fixed.append([y_bike, Vector3(float(ybk[0]), 0, -25.85), 90.0 + float(ybk[1])])
	fixed.append([y_bench, Vector3(9.5, 0, -26.95), 0])
	fixed.append([6, Vector3(10.75, 0, -27.0), rj.randf_range(-8.0, 8.0)])
	fixed.append([y_bench, Vector3(13.5, 0, -20.85), 180])
	fixed.append([111, Vector3(14.75, 0, -20.8), rj.randf_range(-8.0, 8.0)])
	fixed.append([y_sports, Vector3(12.25, 0, -21.0), rj.randf_range(0.0, 360.0)])
	# North-east bin store behind the staff suite: dumpster, recycling row, flattened cartons.
	fixed.append([PropLibrary.id_of("Dumpster"), Vector3(23.4, 0, -26.8), 0])
	for yrb: float in [25.15, 25.8, 26.45]:
		fixed.append([111, Vector3(yrb, 0, -26.95), rj.randf_range(-6.0, 6.0)])
	fixed.append([6, Vector3(21.15, 0, -27.0), rj.randf_range(-8.0, 8.0)])
	fixed.append([6, Vector3(21.8, 0, -27.0), rj.randf_range(-8.0, 8.0)])
	fixed.append([47, Vector3(22.55, 0, -25.6), 12.0])
	fixed.append([47, Vector3(23.35, 0, -25.65), -9.0])
	fixed.append([47, Vector3(22.57, 0.6, -25.6), 27.0])
	# West strip: the kitchen's bins and empty milk crates by its wall.
	fixed.append([PropLibrary.id_of("Dumpster"), Vector3(-26.75, 0, 4.9), 90])
	fixed.append([111, Vector3(-26.95, 0, 6.55), rj.randf_range(-6.0, 6.0)])
	fixed.append([111, Vector3(-26.95, 0, 7.2), rj.randf_range(-6.0, 6.0)])
	var y_milk := PropLibrary.id_of("Milk Crates")
	fixed.append([y_milk, Vector3(-26.95, 0, 3.3), rj.randf_range(-8.0, 8.0)])
	fixed.append([y_milk, Vector3(-26.95, 0, 2.7), rj.randf_range(-8.0, 8.0)])
	fixed.append([y_milk, Vector3(-26.35, 0, 3.0), rj.randf_range(-15.0, 15.0)])
	# East strip: more bike parking by the entrance, a second bin.
	fixed.append([bike_rack, Vector3(26.3, 0, 13.3), 90])
	fixed.append([y_bike, Vector3(25.05, 0, 12.85), rj.randf_range(-4.0, 4.0)])
	fixed.append([y_bike, Vector3(25.05, 0, 13.75), rj.randf_range(-4.0, 4.0)])
	fixed.append([111, Vector3(26.4, 0, -11.65), 0])
	# South-west school garden round the bed: planters, pots, wheelbarrow and sacks.
	fixed.append([y_planter, Vector3(-23.3, 0, 20.72), 0])
	fixed.append([y_planter, Vector3(-21.7, 0, 20.72), 0])
	for ypp: Vector2 in [Vector2(-23.0, 24.2), Vector2(-22.45, 24.75), Vector2(-22.05, 25.35), Vector2(-21.9, 27.1), Vector2(-26.9, 23.3)]:
		fixed.append([y_pot, Vector3(ypp.x, 0, ypp.y), 0])
	fixed.append([PropLibrary.id_of("Wheelbarrow"), Vector3(-21.0, 0, 25.4), 30.0 + rj.randf_range(-8.0, 8.0)])
	var y_sack := PropLibrary.id_of("Sack Pile")
	fixed.append([y_sack, Vector3(-21.6, 0, 23.1), rj.randf_range(-15.0, 15.0)])
	fixed.append([y_sack, Vector3(-20.85, 0, 23.15), rj.randf_range(-15.0, 15.0)])
	fixed.append([y_sack, Vector3(-21.25, 0, 22.45), 90.0 + rj.randf_range(-15.0, 15.0)])
	# South play area off the cafeteria door: bench row with bags, loose balls, a cone slalom.
	fixed.append([y_bench, Vector3(-16.0, 0, 26.95), 180])
	fixed.append([y_bench, Vector3(-9.8, 0, 26.95), 180])
	fixed.append([book_bag, Vector3(-14.85, 0, 26.95), rj.randf_range(-20.0, 20.0)])
	fixed.append([book_bag, Vector3(-10.95, 0, 26.95), rj.randf_range(-20.0, 20.0)])
	fixed.append([book_bag, Vector3(-16.0, 0, 26.2), rj.randf_range(-30.0, 30.0)])
	fixed.append([y_sports, Vector3(-17.25, 0, 26.85), rj.randf_range(0.0, 360.0)])
	for yball: Vector2 in [Vector2(-15.5, 22.4), Vector2(-11.2, 23.9), Vector2(-15.0, 24.6)]:
		fixed.append([45, Vector3(yball.x, 0, yball.y), 0.0])
	for ycz in 4:
		fixed.append([3, Vector3(-10.0, 0, 21.6 + float(ycz) * 1.0), 0.0])
	# South picnic spots: three tables west of the middle, two by the four-square court.
	for ypt2: Vector2 in [Vector2(-4.6, 24.5), Vector2(5.2, 23.0)]:
		fixed.append([39, Vector3(ypt2.x, 0, ypt2.y), 0])
	for ytop: Vector3 in [Vector3(-4.95, 0.79, 24.3), Vector3(-4.2, 0.79, 24.7), Vector3(4.85, 0.79, 23.2),
			Vector3(5.55, 0.79, 22.8), Vector3(-7.7, 0.79, 24.75), Vector3(8.35, 0.79, 24.3)]:
		fixed.append([[46, bottle, lunchbox][int(absf(ytop.x * 10.0)) % 3], ytop, rj.randf_range(-25.0, 25.0)])
	fixed.append([6, Vector3(-3.15, 0, 20.75), 0])
	fixed.append([111, Vector3(-3.8, 0, 20.75), 0])
	fixed.append([PropLibrary.id_of("Cooler"), Vector3(6.9, 0, 26.6), rj.randf_range(-15.0, 15.0)])
	# Games corner by the hoop: ball cart, loose balls, bench with kit bags.
	fixed.append([PropLibrary.id_of("Ball Cart"), Vector3(15.65, 0, 20.85), rj.randf_range(-6.0, 6.0)])
	for yball2: Vector2 in [Vector2(11.9, 23.4), Vector2(9.4, 21.3), Vector2(13.0, 22.0), Vector2(10.6, 24.2)]:
		fixed.append([45, Vector3(yball2.x, 0, yball2.y), 0.0])
	fixed.append([y_bench, Vector3(14.8, 0, 26.95), 180])
	fixed.append([y_sports, Vector3(13.4, 0, 26.9), rj.randf_range(-20.0, 20.0)])
	fixed.append([g_water, Vector3(16.0, 0, 26.9), rj.randf_range(-15.0, 15.0)])
	fixed.append([6, Vector3(11.6, 0, 26.95), 0])
	# South-east: bench and pots by the corner hedge.
	fixed.append([y_bench, Vector3(21.35, 0, 26.55), 180])
	fixed.append([6, Vector3(19.35, 0, 26.6), 0])
	for ypp2: Vector2 in [Vector2(19.0, 20.8), Vector2(19.6, 20.75), Vector2(22.6, 20.8)]:
		fixed.append([y_pot, Vector3(ypp2.x, 0, ypp2.y), 0])

	# --- School yard architecture: entrance canopy, hedges, garden bed, boundary pilasters
	# and murals, plus a paved connection from the entrance to the south yard.
	blocks.append({"r": Vector4(27.55, -1.75, 0.22, 0.22), "h": 3.45, "color": steel, "mat": "painted_metal"})
	blocks.append({"r": Vector4(27.55, 1.75, 0.22, 0.22), "h": 3.45, "color": steel, "mat": "painted_metal"})
	platforms.append({"r": Vector4(26.0, 0.0, 3.6, 4.4), "y": 3.55, "t": 0.2,
		"color": Color(0.16, 0.26, 0.4), "mat": "painted_metal"})
	panels.append([Vector3(26.0, 3.44, 2.24), Vector3(3.8, 0.24, 0.18), Color(0.12, 0.19, 0.3), "painted_metal"])
	panels.append([Vector3(26.0, 3.44, -2.24), Vector3(3.8, 0.24, 0.18), Color(0.12, 0.19, 0.3), "painted_metal"])
	panels.append([Vector3(27.84, 3.44, 0.0), Vector3(0.18, 0.24, 4.6), Color(0.12, 0.19, 0.3), "painted_metal"])
	for door_z: float in [-2.75, 2.75]:
		panels.append([Vector3(24.34, 1.45, door_z), Vector3(0.07, 2.7, 1.6),
			Color(0.16, 0.24, 0.32), "painted_metal"])
		panels.append([Vector3(24.39, 1.75, door_z), Vector3(0.02, 1.4, 1.05),
			Color(0.62, 0.78, 0.92, 0.55), "glass"])
		panels.append([Vector3(24.4, 1.15, door_z + (0.5 if door_z > 0 else -0.5)),
			Vector3(0.03, 0.05, 0.22), Color(0.72, 0.7, 0.62), "metal"])
	blocks.append({"r": Vector4(-24.75, 27.25, 5.0, 0.6), "h": 0.85,
		"color": Color(0.28, 0.48, 0.27), "mat": "grass"})
	blocks.append({"r": Vector4(24.5, 27.25, 5.0, 0.6), "h": 0.85,
		"color": Color(0.3, 0.5, 0.28), "mat": "grass"})
	blocks.append({"r": Vector4(-27.25, 17.0, 0.6, 8.0), "h": 0.8,
		"color": Color(0.27, 0.46, 0.26), "mat": "grass"})
	blocks.append({"r": Vector4(27.25, 17.0, 0.6, 8.0), "h": 0.8,
		"color": Color(0.29, 0.49, 0.27), "mat": "grass"})
	blocks.append({"r": Vector4(-25.2, 25.2, 3.4, 1.3), "h": 0.45,
		"color": Color(0.36, 0.27, 0.18), "mat": "dirt"})
	for flower: Array in [[-26.4, 25.0, Color(0.85, 0.35, 0.3)], [-25.7, 25.3, Color(0.95, 0.8, 0.25)],
			[-25.0, 24.9, Color(0.85, 0.45, 0.75)], [-24.3, 25.3, Color(0.95, 0.6, 0.2)],
			[-23.8, 25.0, Color(0.9, 0.9, 0.85)]]:
		panels.append([Vector3(float(flower[0]), 0.52, float(flower[1])),
			Vector3(0.24, 0.16, 0.24), flower[2]])
	panels.append([Vector3(-25.2, 0.5, 25.2), Vector3(3.3, 0.12, 1.2), Color(0.32, 0.4, 0.24), "dirt"])
	# The yard boundary is a low brick wall with green railings ("boundary_style"), so the
	# street and houses outside show through; nothing is mounted on it any more.
	# Yard lamps (real helpers for night) and a gravel path from the entrance to the south yard.
	for lamp_pos: Vector3 in [Vector3(27.25, 0, -8.0), Vector3(27.25, 0, 8.0),
			Vector3(-27.25, 0, -8.0), Vector3(-27.25, 0, 8.0),
			Vector3(-20.0, 0, 26.9), Vector3(20.0, 0, 26.9),
			Vector3(-12.8, 0, 26.9), Vector3(-2.0, 0, 26.9), Vector3(12.8, 0, 26.9),
			Vector3(-20.0, 0, -26.9), Vector3(20.0, 0, -26.9)]:
		dressing.append([id_park_lamp, lamp_pos, 0])


	# --- Painted walls, whiteboards, noticeboards and room colour accents ---------
	panels.append([Vector3(-20.0, 2.2, -4.24), Vector3(2.6, 1.2, 0.02), Color(0.84, 0.78, 0.58)])
	for alpha: Array in [[-20.8, 2.4, Color(0.8, 0.25, 0.2)], [-20.0, 2.1, Color(0.2, 0.45, 0.75)], [-19.2, 2.35, Color(0.25, 0.6, 0.3)]]:
		panels.append([Vector3(float(alpha[0]), float(alpha[1]), -4.27), Vector3(0.3, 0.3, 0.02), alpha[2]])
	# Classrooms B and A (mirrored): feature wall under the windows, whiteboard on the
	# shared divider (the pupils face it), framed pupil art on the north wall.
	for m: float in [1.0, -1.0]:
		var feature := Color(0.38, 0.55, 0.58) if m > 0.0 else Color(0.55, 0.62, 0.48)
		panels.append([_mxv(m, Vector3(-0.1, 1.85, -19.76)), Vector3(7.8, 1.8, 0.02), feature])
		panels.append([_mxv(m, Vector3(-7.78, 2.1, -15.5)), Vector3(0.04, 1.65, 4.4), Color(0.22, 0.25, 0.27)])
		panels.append([_mxv(m, Vector3(-7.75, 2.1, -15.5)), Vector3(0.02, 1.48, 4.2), chalk])
		for stroke2: Array in [[-16.6, 2.3, 1.6, Color(0.8, 0.4, 0.2)], [-14.2, 2.15, 1.4, Color(0.2, 0.5, 0.75)], [-15.4, 1.8, 1.0, Color(0.55, 0.3, 0.65)]]:
			panels.append([_mxv(m, Vector3(-7.73, float(stroke2[1]), float(stroke2[0]) - (0.6 if m < 0.0 else 0.0))), Vector3(0.008, 0.035, float(stroke2[2])), stroke2[3]])
		panels.append([_mxv(m, Vector3(-7.73, 1.05, -15.5)), Vector3(0.03, 0.16, 4.2), Color(0.32, 0.36, 0.34)])
		for art_b: Array in [[-2.6, Color(0.75, 0.42, 0.3)], [-0.0, Color(0.3, 0.52, 0.72)], [2.6, Color(0.52, 0.7, 0.4)]]:
			panels.append([_mxv(m, Vector3(float(art_b[0]), 1.95, -19.74)), Vector3(1.0, 0.8, 0.03), frame, "wood"])
			panels.append([_mxv(m, Vector3(float(art_b[0]), 1.95, -19.72)), Vector3(0.84, 0.64, 0.02), art_b[1]])
	# Classroom A: alphabet cards above its board.
	for ai2 in 7:
		panels.append([Vector3(-8.23, 3.42, -17.3 + float(ai2) * 0.6), Vector3(0.03, 0.44, 0.5),
			[Color(0.9, 0.55, 0.45), Color(0.95, 0.78, 0.38), Color(0.55, 0.78, 0.5), Color(0.45, 0.68, 0.85),
			Color(0.72, 0.52, 0.82), Color(0.95, 0.62, 0.4), Color(0.4, 0.75, 0.72)][ai2]])
	for art2: Array in [[-12.4, Color(0.25, 0.5, 0.7)], [-14.2, Color(0.4, 0.62, 0.42)]]:
		panels.append([Vector3(7.76, 2.25, float(art2[0])), Vector3(0.03, 0.95, 1.1), Color(0.23, 0.18, 0.14)])
		panels.append([Vector3(7.73, 2.25, float(art2[0])), Vector3(0.02, 0.78, 0.92), art2[1]])
	panels.append([Vector3(-5.5, 2.2, -4.24), Vector3(2.8, 1.1, 0.02), Color(0.82, 0.74, 0.56)])
	for poster2: Array in [[-6.4, 2.3, Color(0.85, 0.45, 0.2)], [-5.5, 2.05, Color(0.25, 0.55, 0.75)], [-4.6, 2.3, Color(0.55, 0.3, 0.65)]]:
		panels.append([Vector3(float(poster2[0]), float(poster2[1]), -4.27), Vector3(0.5, 0.4, 0.02), poster2[2]])
	# Staff room: warm backsplash, upper cabinets, noticeboard and a wall clock.
	panels.append([Vector3(15.9, 1.45, -19.62), Vector3(4.6, 0.8, 0.02), Color(0.4, 0.56, 0.55), "tile"])
	for cz3: float in [14.3, 16.0, 17.35]:
		panels.append([Vector3(cz3, 2.35, -19.53), Vector3(1.7, 0.75, 0.4), cream, "painted"])
		panels.append([Vector3(cz3, 2.0, -19.32), Vector3(0.18, 0.05, 0.03), Color(0.2, 0.22, 0.24)])
	panels.append([Vector3(16.5, 2.2, -4.24), Vector3(3.4, 1.2, 0.02), Color(0.45, 0.32, 0.2), "wood"])
	for paper2: Array in [[15.6, 2.4, Color(0.95, 0.95, 0.88)], [16.7, 2.1, Color(0.92, 0.85, 0.55)], [17.7, 2.35, Color(0.8, 0.9, 0.95)]]:
		panels.append([Vector3(float(paper2[0]), float(paper2[1]), -4.27), Vector3(0.55, 0.4, 0.02), paper2[2]])
	# Hallway: noticeboards above the locker banks, an entrance mural and framed art.
	for board: Array in [[-22.25, 0.64, 1.0, 2.8], [-8.25, 0.64, 1.0, 3.6], [-21.05, 3.76, -1.0, 4.2],
			[-9.05, 3.76, -1.0, 3.4], [8.05, 3.76, -1.0, 3.2], [16.6, -3.76, 1.0, 2.6]]:
		var bw: float = float(board[3])
		var bdir: float = float(board[2])
		panels.append([Vector3(float(board[0]), 2.55, float(board[1])), Vector3(bw, 0.9, 0.03), Color(0.42, 0.3, 0.18)])
		panels.append([Vector3(float(board[0]), 2.55, float(board[1]) + 0.02 * bdir), Vector3(bw - 0.3, 0.72, 0.02), Color(0.78, 0.68, 0.5)])
		for paper_i in 2:
			panels.append([Vector3(float(board[0]) + (paper_i * 2 - 1) * bw * 0.22, 2.55, float(board[1]) + 0.04 * bdir),
				Vector3(0.68, 0.34, 0.01), Color(0.93, 0.9, 0.8) if paper_i == 0 else Color(0.86, 0.78, 0.55)])
	panels.append([Vector3(-23.75, 2.25, 2.2), Vector3(0.03, 2.3, 3.0), Color(0.22, 0.38, 0.58)])
	panels.append([Vector3(-23.72, 2.75, 2.2), Vector3(0.03, 0.75, 2.4), Color(0.94, 0.76, 0.25)])
	panels.append([Vector3(-23.69, 2.75, 2.2), Vector3(0.02, 0.56, 2.0), Color(0.16, 0.3, 0.5)])
	for art3: Array in [[20.6, Color(0.65, 0.38, 0.22)], [-18.0, Color(0.28, 0.5, 0.62)]]:
		var art3_z: float = -3.76 if float(art3[0]) > 0.0 else 0.64
		panels.append([Vector3(float(art3[0]), 2.55, art3_z), Vector3(1.6, 0.85, 0.04), Color(0.23, 0.18, 0.14)])
		panels.append([Vector3(float(art3[0]), 2.55, art3_z + 0.03), Vector3(1.4, 0.67, 0.02), art3[1]])
	# Cafeteria: tiled backsplash and menu boards behind the counter, a bright south wall.
	panels.append([Vector3(-23.78, 1.6, 9.0), Vector3(0.02, 1.4, 8.4), Color(0.65, 0.72, 0.7)])
	# menu boards hang over the serving counter, readable from the dining hall
	for mz: float in [7.0, 9.0, 11.0]:
		panels.append([Vector3(-18.0, 2.75, mz), Vector3(0.05, 0.8, 1.5), Color(0.16, 0.22, 0.26)])
		panels.append([Vector3(-17.97, 2.75, mz), Vector3(0.02, 0.64, 1.34), Color(0.2, 0.3, 0.26)])
		for line_i in 2:
			panels.append([Vector3(-17.955, 2.86 - line_i * 0.22, mz), Vector3(0.01, 0.035, 0.9), Color(0.9, 0.86, 0.7)])
		for rod: float in [-0.55, 0.55]:
			panels.append([Vector3(-18.0, 3.6, mz + rod), Vector3(0.02, 0.9, 0.02), Color(0.4, 0.42, 0.44), "metal"])
	# Cafeteria south wall: framed lunch posters sit below the high windows, never over them.
	for art4: Array in [[-22.0, Color(0.2, 0.45, 0.7)], [-9.8, Color(0.85, 0.4, 0.2)], [-2.6, Color(0.3, 0.6, 0.3)]]:
		panels.append([Vector3(float(art4[0]), 2.2, 19.73), Vector3(1.6, 0.9, 0.04), frame, "wood"])
		panels.append([Vector3(float(art4[0]), 2.2, 19.7), Vector3(1.4, 0.72, 0.02), art4[1]])
	# Gym: safety padding strips, a red/blue wall band and a scoreboard backing.
	panels.append([Vector3(18.78, 0.75, 10.3), Vector3(0.02, 1.3, 4.4), Color(0.28, 0.42, 0.66)])
	panels.append([Vector3(-0.78, 0.75, 10.0), Vector3(0.02, 1.3, 12.0), Color(0.62, 0.3, 0.28)])
	panels.append([Vector3(18.78, 2.9, 10.0), Vector3(0.02, 0.28, 11.0), Color(0.92, 0.83, 0.55)])
	panels.append([Vector3(-0.78, 2.9, 10.0), Vector3(0.02, 0.28, 15.0), Color(0.92, 0.83, 0.55)])
	for banner: Array in [[0.35, Color(0.8, 0.3, 0.25)], [16.0, Color(0.25, 0.45, 0.7)]]:
		panels.append([Vector3(float(banner[0]), 3.55, 4.24), Vector3(2.2, 0.7, 0.04), banner[1]])
	panels.append([Vector3(9.0, 3.15, 4.22), Vector3(5.0, 1.2, 0.02), Color(0.12, 0.14, 0.16)])
	# Yard: a blue entrance canopy band and school sign backing on the east wall.
	panels.append([Vector3(24.21, 3.35, 0.0), Vector3(0.01, 0.16, 5.4), Color(0.18, 0.3, 0.5)])
	panels.append([Vector3(24.21, 2.95, 0.0), Vector3(0.01, 1.3, 4.6), Color(0.12, 0.18, 0.26)])
	panels.append([Vector3(24.21, 2.95, 0.0), Vector3(0.012, 1.1, 4.2), Color(0.2, 0.34, 0.56)])
	# --- Furniture fronts so big solid blocks read as real desks, counters and shelves ---
	var book_cols: Array[Color] = [Color(0.7, 0.25, 0.22), Color(0.22, 0.42, 0.68), Color(0.86, 0.7, 0.24),
		Color(0.24, 0.56, 0.3), Color(0.55, 0.3, 0.62), Color(0.85, 0.55, 0.25)]
	# Classrooms B and A (mirrored): cubby front on the back wall, teacher desk front.
	for m: float in [1.0, -1.0]:
		panels.append([_mxv(m, Vector3(3.39, 0.5, -12.0)), Vector3(0.02, 0.98, 1.5), Color(0.34, 0.23, 0.14)])
		for sy3: float in [0.34, 0.68]:
			panels.append([_mxv(m, Vector3(3.38, sy3, -12.0)), Vector3(0.03, 0.04, 1.5), Color(0.46, 0.32, 0.19)])
		for dz3: float in [-0.25, 0.25]:
			panels.append([_mxv(m, Vector3(3.38, 0.5, -12.0 + dz3)), Vector3(0.03, 1.0, 0.045), Color(0.46, 0.32, 0.19)])
		for bin_j in 3:
			panels.append([_mxv(m, Vector3(3.37, 0.18, -12.5 + float(bin_j) * 0.5)), Vector3(0.05, 0.24, 0.36),
				book_cols[bin_j % book_cols.size()]])
			panels.append([_mxv(m, Vector3(3.37, 0.52, -12.5 + float(bin_j) * 0.5)), Vector3(0.05, 0.26, 0.34),
				book_cols[(bin_j + 2) % book_cols.size()], "fabric"])
		var tdz := -18.3 if m < 0.0 else -12.8 # B's teacher desk moved south (map pass 1.19.0)
		panels.append([_mxv(m, Vector3(-5.84, 0.42, tdz)), Vector3(0.03, 0.52, 1.46), Color(0.57, 0.43, 0.28)])
		panels.append([_mxv(m, Vector3(-5.84, 0.1, tdz)), Vector3(0.03, 0.14, 1.46), Color(0.3, 0.21, 0.13)])
		for oz2: float in [-0.4, 0.4]:
			panels.append([_mxv(m, Vector3(-5.82, 0.48, tdz + oz2)), Vector3(0.02, 0.035, 0.4), Color(0.28, 0.3, 0.32)])
	# Science prep bench edge and a periodic-table style chart above it.
	panels.append([Vector3(7.08, 0.9, -13.9), Vector3(0.03, 0.05, 2.8), Color(0.55, 0.57, 0.6), "metal"])
	panels.append([Vector3(4.22, 2.05, -13.4), Vector3(0.02, 1.0, 1.7), Color(0.95, 0.95, 0.92)])
	var chart_cols: Array[Color] = [Color(0.85, 0.45, 0.4), Color(0.95, 0.75, 0.35), Color(0.5, 0.75, 0.5), Color(0.45, 0.6, 0.85)]
	for ci2 in 18:
		for ri2 in 5:
			if (ri2 == 0 and ci2 > 0 and ci2 < 17) or (ri2 in [1, 2] and ci2 > 1 and ci2 < 12):
				continue # the gap in the top rows of a periodic table
			panels.append([Vector3(4.232, 2.35 - float(ri2) * 0.15, -12.652 - float(ci2) * 0.088), Vector3(0.026, 0.1, 0.062),
				chart_cols[0 if ci2 < 2 else (1 if ci2 < 12 else (2 if ci2 < 17 else 3))]])
	# Library: reading lamp glow strip and a notice board by the corridor door.
	panels.append([Vector3(0.62, 2.1, -9.4), Vector3(0.02, 0.9, 1.4), Color(0.45, 0.32, 0.2), "wood"])
	for note: Array in [[-9.75, 2.25, Color(0.95, 0.95, 0.88)], [-9.15, 2.0, Color(0.92, 0.85, 0.55)]]:
		panels.append([Vector3(0.64, float(note[1]), float(note[0])), Vector3(0.02, 0.3, 0.24), note[2]])
	# Music room: a staff-lines board above the piano.
	panels.append([Vector3(-7.77, 2.3, -9.6), Vector3(0.03, 0.9, 1.8), Color(0.93, 0.94, 0.9)])
	for line_i in 5:
		panels.append([Vector3(-7.75, 2.06 + float(line_i) * 0.12, -9.6), Vector3(0.01, 0.015, 1.6), Color(0.15, 0.15, 0.17)])

	# --- Lived-in detail: real clocks, classroom displays, coat hooks, projectors, kitchen
	# clutter, a serving sneeze guard and gym padding. All of it is non-colliding dressing.
	_wall_clock(panels, Vector3(-8.23, 2.8, -12.4), "nx")
	_wall_clock(panels, Vector3(-7.77, 2.8, -12.5), "px")
	_wall_clock(panels, Vector3(23.77, 2.8, -9.0), "nx")
	_wall_clock(panels, Vector3(17.5, 2.75, 3.77), "nz")
	_wall_clock(panels, Vector3(-1.23, 2.7, 6.2), "nx")
	_wall_clock(panels, Vector3(23.77, 3.3, 17.4), "nx")
	# Lost property (old classroom A east wall): a world map.
	panels.append([Vector3(-8.25, 2.2, -7.4), Vector3(0.03, 1.35, 2.3), frame, "wood"])
	panels.append([Vector3(-8.28, 2.2, -7.4), Vector3(0.02, 1.15, 2.1), Color(0.36, 0.58, 0.74)])
	for land: Array in [[-7.4, 2.35, 0.55, 0.42], [-7.8, 2.02, 0.35, 0.3], [-6.95, 2.62, 0.42, 0.26]]:
		panels.append([Vector3(-8.3, float(land[1]), float(land[0])),
			Vector3(0.01, float(land[3]), float(land[2])), Color(0.38, 0.65, 0.35)])
	for art_a: Array in [[-5.6, Color(0.55, 0.7, 0.4), 0.9, 0.7], [-7.6, Color(0.75, 0.45, 0.65), 0.9, 0.7]]:
		panels.append([Vector3(-23.77, 2.15, float(art_a[0])), Vector3(0.03, float(art_a[3]), float(art_a[2])),
			frame, "wood"])
		panels.append([Vector3(-23.75, 2.15, float(art_a[0])), Vector3(0.02, float(art_a[3]) - 0.16,
			float(art_a[2]) - 0.18), art_a[1]])
	# Projector and cable tray in each classroom, pointing at the board on the divider.
	for m: float in [1.0, -1.0]:
		panels.append([_mxv(m, Vector3(-3.6, 3.86, -15.5)), Vector3(0.08, 0.18, 0.08), Color(0.28, 0.3, 0.32), "metal"])
		panels.append([_mxv(m, Vector3(-3.6, 3.72, -15.5)), Vector3(0.42, 0.2, 0.62), Color(0.8, 0.79, 0.74), "painted"])
		panels.append([_mxv(m, Vector3(-3.84, 3.72, -15.5)), Vector3(0.06, 0.13, 0.13), Color(0.16, 0.2, 0.24), "glass"])
		panels.append([_mxv(m, Vector3(-1.3, 3.94, -15.5)), Vector3(4.4, 0.035, 0.06), Color(0.5, 0.5, 0.48), "metal"])
	# Art store sink in the counter, mirror and paper towels above it.
	panels.append([Vector3(7.45, 0.91, -18.95), Vector3(0.44, 0.02, 0.5), Color(0.32, 0.36, 0.38), "metal"])
	panels.append([Vector3(7.75, 1.02, -18.95), Vector3(0.05, 0.24, 0.05), Color(0.62, 0.64, 0.66), "metal"])
	panels.append([Vector3(7.66, 1.12, -18.95), Vector3(0.18, 0.05, 0.05), Color(0.62, 0.64, 0.66), "metal"])
	panels.append([Vector3(7.77, 1.75, -18.95), Vector3(0.03, 0.7, 0.85), frame, "wood"])
	panels.append([Vector3(7.75, 1.75, -18.95), Vector3(0.02, 0.6, 0.75), Color(0.62, 0.76, 0.86), "mirror", Vector3(-1, 0, 0)])
	panels.append([Vector3(7.73, 1.3, -18.3), Vector3(0.1, 0.25, 0.2), Color(0.8, 0.8, 0.78), "painted"])
	panels.append([Vector3(7.74, 2.9, -6.0), Vector3(0.06, 0.26, 1.7), Color(0.93, 0.93, 0.9), "painted"])
	panels.append([Vector3(7.7, 2.9, -6.0), Vector3(0.03, 0.1, 1.1), Color(0.55, 0.55, 0.52), "metal"])
	# Staff room: utensil rail, mugs, fruit, staff photos and coats by the door.
	panels.append([Vector3(15.9, 1.78, -19.56), Vector3(3.6, 0.04, 0.04), Color(0.36, 0.38, 0.4), "metal"])
	for utensil_x: float in [14.5, 15.2, 15.9, 16.6, 17.3]:
		panels.append([Vector3(utensil_x, 1.66, -19.56), Vector3(0.05, 0.22, 0.04),
			Color(0.6, 0.62, 0.6), "metal"])
	for mug_i in 4:
		panels.append([Vector3(16.6 + float(mug_i) * 0.4, 1.01, -19.2), Vector3(0.13, 0.13, 0.13),
			[Color(0.8, 0.35, 0.3), Color(0.3, 0.55, 0.75), Color(0.9, 0.82, 0.55), Color(0.4, 0.65, 0.45)][mug_i], "painted"])
	panels.append([Vector3(13.3, 0.8, -14.75), Vector3(0.28, 0.07, 0.28), Color(0.35, 0.25, 0.18), "wood"])
	for fruit_i in 3:
		panels.append([Vector3(13.22 + float(fruit_i) * 0.08, 0.86, -14.77 + float(fruit_i % 2) * 0.08),
			Vector3(0.1, 0.1, 0.1), [Color(0.85, 0.55, 0.2), Color(0.75, 0.25, 0.2), Color(0.5, 0.7, 0.3)][fruit_i], "painted"])
	for photo_i in 3:
		panels.append([Vector3(23.77, 2.25, -15.4 - float(photo_i) * 1.7), Vector3(0.03, 0.75, 1.05),
			frame, "wood"])
		panels.append([Vector3(23.75, 2.25, -15.4 - float(photo_i) * 1.7), Vector3(0.02, 0.6, 0.9),
			[Color(0.55, 0.65, 0.75), Color(0.7, 0.55, 0.4), Color(0.5, 0.65, 0.5)][photo_i]])
	panels.append([Vector3(10.4, 1.7, -4.24), Vector3(1.8, 0.05, 0.06), Color(0.4, 0.42, 0.44), "metal"])
	for coat2 in 2:
		panels.append([Vector3(9.95 + float(coat2) * 0.9, 1.58, -4.26), Vector3(0.05, 0.14, 0.1),
			Color(0.35, 0.37, 0.4), "metal"])
		panels.append([Vector3(9.95 + float(coat2) * 0.9, 1.18, -4.32), Vector3(0.4, 0.68, 0.12),
			Color(0.35, 0.4, 0.5) if coat2 == 0 else Color(0.55, 0.35, 0.3), "fabric"])
	# Hallway: benches, a class-photo strip, alarm/extinguisher stations and ceiling vents.
	for bench_x: float in [-16.5, 20.6]:
		blocks.append({"r": Vector4(bench_x, 3.5, 2.4, 0.55), "h": 0.45,
			"color": Color(0.5, 0.36, 0.23), "mat": "wood"})
		panels.append([Vector3(bench_x, 0.47, 3.5), Vector3(2.5, 0.05, 0.65), Color(0.58, 0.42, 0.27), "wood"])
		for leg_x2: float in [bench_x - 1.0, bench_x + 1.0]:
			panels.append([Vector3(leg_x2, 0.22, 3.5), Vector3(0.1, 0.45, 0.5), Color(0.36, 0.25, 0.16), "wood"])
	for pic_i in 4:
		panels.append([Vector3(-6.2 + float(pic_i) * 1.25, 2.0, 3.77), Vector3(0.95, 0.72, 0.04),
			frame, "wood"])
		panels.append([Vector3(-6.2 + float(pic_i) * 1.25, 2.0, 3.75), Vector3(0.8, 0.58, 0.02),
			[Color(0.6, 0.72, 0.82), Color(0.8, 0.7, 0.55), Color(0.55, 0.7, 0.6), Color(0.75, 0.6, 0.65)][pic_i]])
	panels.append([Vector3(0.35, 2.45, 0.64), Vector3(0.35, 0.35, 0.08), Color(0.8, 0.2, 0.15), "painted"])
	panels.append([Vector3(0.35, 2.45, 0.68), Vector3(0.16, 0.16, 0.02), Color(0.95, 0.9, 0.85), "painted"])
	panels.append([Vector3(11.4, 1.25, 0.66), Vector3(0.55, 0.95, 0.12), Color(0.72, 0.2, 0.16), "painted_metal"])
	panels.append([Vector3(11.4, 1.25, 0.73), Vector3(0.35, 0.6, 0.03), Color(0.82, 0.86, 0.88, 0.5), "glass"])
	for vent_x: float in [-17.0, 0.0, 17.0]:
		panels.append([Vector3(vent_x, 3.94, 2.2), Vector3(0.85, 0.04, 0.45), Color(0.35, 0.37, 0.38), "metal"])
	# Cafeteria: sneeze guard over the serving line, condiments station and north-wall posters.
	panels.append([Vector3(-18.0, 1.4, 9.0), Vector3(0.04, 0.55, 5.8), Color(0.65, 0.8, 0.9, 0.55), "glass"])
	panels.append([Vector3(-18.0, 1.7, 9.0), Vector3(0.07, 0.05, 5.9), Color(0.4, 0.42, 0.44), "metal"])
	for post_z: float in [6.15, 9.0, 11.85]:
		panels.append([Vector3(-18.0, 1.4, post_z), Vector3(0.06, 0.55, 0.06), Color(0.4, 0.42, 0.44), "metal"])
	blocks.append({"r": Vector4(-2.35, 17.6, 1.0, 0.75), "h": 0.9,
		"color": Color(0.52, 0.38, 0.24), "mat": "wood"})
	panels.append([Vector3(-2.35, 0.93, 17.6), Vector3(1.1, 0.05, 0.85), Color(0.58, 0.42, 0.27), "wood"])
	for cond: Array in [[-2.7, 17.6, Color(0.85, 0.3, 0.25)], [-2.4, 17.45, Color(0.9, 0.82, 0.4)],
			[-2.1, 17.6, Color(0.35, 0.55, 0.3)], [-2.4, 17.8, Color(0.5, 0.4, 0.3)]]:
		panels.append([Vector3(float(cond[0]), 1.05, float(cond[1])), Vector3(0.14, 0.24, 0.14),
			cond[2], "painted"])
	for caf_art: Array in [[-21.5, Color(0.9, 0.85, 0.55), 1.5, 0.9], [-8.5, Color(0.55, 0.75, 0.85), 1.6, 0.95]]:
		panels.append([Vector3(float(caf_art[0]), 2.25, 4.23), Vector3(float(caf_art[2]), float(caf_art[3]), 0.04),
			frame, "wood"])
		panels.append([Vector3(float(caf_art[0]), 2.25, 4.26), Vector3(float(caf_art[2]) - 0.16,
			float(caf_art[3]) - 0.16, 0.02), caf_art[1]])
	# Gym: low wall padding between the banners, scoreboard trim and bleacher aisle handrails.
	panels.append([Vector3(7.5, 0.8, 4.24), Vector3(4.6, 1.2, 0.06), Color(0.28, 0.42, 0.66), "fabric"])
	panels.append([Vector3(14.2, 0.8, 4.24), Vector3(4.6, 1.2, 0.06), Color(0.62, 0.3, 0.28), "fabric"])
	panels.append([Vector3(9.0, 3.78, 4.21), Vector3(5.35, 0.1, 0.04), Color(0.72, 0.62, 0.3), "metal"])
	panels.append([Vector3(9.0, 2.52, 4.21), Vector3(5.35, 0.1, 0.04), Color(0.72, 0.62, 0.3), "metal"])
	panels.append([Vector3(6.35, 3.15, 4.21), Vector3(0.1, 1.36, 0.04), Color(0.72, 0.62, 0.3), "metal"])
	panels.append([Vector3(11.65, 3.15, 4.21), Vector3(0.1, 1.36, 0.04), Color(0.72, 0.62, 0.3), "metal"])
	for banner3: Array in [[4.8, Color(0.95, 0.78, 0.35)], [13.2, Color(0.95, 0.78, 0.35)]]:
		panels.append([Vector3(float(banner3[0]), 3.55, 4.20), Vector3(2.3, 0.78, 0.04), banner3[1], "painted"])
	for rail_x: float in [5.2, 12.8]:
		panels.append([Vector3(rail_x, 1.45, 17.35), Vector3(0.06, 0.06, 1.4), Color(0.4, 0.42, 0.44), "metal"])
		panels.append([Vector3(rail_x, 1.15, 18.0), Vector3(0.06, 0.55, 0.06), Color(0.4, 0.42, 0.44), "metal"])
		panels.append([Vector3(rail_x, 0.72, 17.35), Vector3(0.06, 1.45, 0.06), Color(0.4, 0.42, 0.44), "metal"])
	# Crown moulding just under the ceiling edge, room by room (visual only).
	for crown: Array in [
			[Vector3(-16.0, 3.9, -19.77), Vector3(16.0, 0.06, 0.06), trim],
			[Vector3(-16.0, 3.9, -4.23), Vector3(16.0, 0.06, 0.06), trim],
			[Vector3(-23.77, 3.9, -12.0), Vector3(0.06, 0.06, 15.8), trim],
			[Vector3(-8.23, 3.9, -12.0), Vector3(0.06, 0.06, 15.8), trim],
			[Vector3(0.0, 3.9, -19.77), Vector3(16.0, 0.06, 0.06), trim],
			[Vector3(0.0, 3.9, -4.23), Vector3(16.0, 0.06, 0.06), trim],
			[Vector3(-7.77, 3.9, -12.0), Vector3(0.06, 0.06, 15.8), trim],
			[Vector3(7.77, 3.9, -12.0), Vector3(0.06, 0.06, 15.8), trim],
			[Vector3(16.0, 3.9, -19.77), Vector3(16.0, 0.06, 0.06), trim],
			[Vector3(16.0, 3.9, -4.23), Vector3(16.0, 0.06, 0.06), trim],
			[Vector3(8.23, 3.9, -12.0), Vector3(0.06, 0.06, 15.8), trim],
			[Vector3(23.77, 3.9, -12.0), Vector3(0.06, 0.06, 15.8), trim],
			[Vector3(-2.6, 3.9, 0.63), Vector3(42.4, 0.06, 0.06), trim],
		[Vector3(21.5, 3.9, -3.77), Vector3(4.6, 0.06, 0.06), trim],
			[Vector3(0.0, 3.9, 3.77), Vector3(47.6, 0.06, 0.06), trim],
			[Vector3(-23.77, 3.9, 0.0), Vector3(0.06, 0.06, 7.6), trim],
			[Vector3(23.77, 3.9, 0.0), Vector3(0.06, 0.06, 7.6), trim],
			[Vector3(-12.5, 3.9, 4.23), Vector3(23.0, 0.06, 0.06), trim],
			[Vector3(-12.5, 3.9, 19.77), Vector3(23.0, 0.06, 0.06), trim],
			[Vector3(-23.77, 3.9, 12.0), Vector3(0.06, 0.06, 15.8), trim],
			[Vector3(-1.23, 3.9, 12.0), Vector3(0.06, 0.06, 15.8), trim],
			[Vector3(11.5, 3.9, 4.23), Vector3(25.0, 0.06, 0.06), trim],
			[Vector3(11.5, 3.9, 19.77), Vector3(25.0, 0.06, 0.06), trim],
			[Vector3(-0.77, 3.9, 12.0), Vector3(0.06, 0.06, 15.8), trim],
			[Vector3(23.77, 3.9, 12.0), Vector3(0.06, 0.06, 15.8), trim]]:
		panels.append([crown[0], crown[1], crown[2], "wood"])
	for banner4: float in [1.0, 10.0, 21.0]:
		panels.append([Vector3(banner4, 3.55, 19.78), Vector3(2.32, 0.8, 0.04), Color(0.62, 0.52, 0.3), "metal"])
	# Hanging plants soften the classroom/staff ceiling corners.
	for hp: Vector2 in [Vector2(-23.1, -18.9), Vector2(7.1, -18.9), Vector2(23.1, -18.9), Vector2(-5.9, -18.9)]:
		panels.append([Vector3(hp.x, 3.7, hp.y), Vector3(0.025, 0.52, 0.025), Color(0.32, 0.3, 0.27), "metal"])
		panels.append([Vector3(hp.x, 3.34, hp.y), Vector3(0.28, 0.22, 0.28), Color(0.6, 0.34, 0.24), "painted"])
		bushes.append([Vector3(hp.x, 3.4, hp.y), 0.24])
	# South school facade: a big painted sign wall and flagpole facing the yard.
	panels.append([Vector3(0.0, 2.1, 20.23), Vector3(4.6, 1.55, 0.04), Color(0.16, 0.34, 0.24), "painted"])
	panels.append([Vector3(0.0, 2.48, 20.28), Vector3(0.7, 0.7, 0.03), Color(0.95, 0.78, 0.22), "painted"])
	panels.append([Vector3(-0.15, 2.48, 20.3), Vector3(0.18, 0.44, 0.02), Color(0.16, 0.15, 0.12), "painted"])
	panels.append([Vector3(0.15, 2.56, 20.3), Vector3(0.9, 0.12, 0.02), Color(0.16, 0.15, 0.12), "painted"])
	blocks.append({"r": Vector4(-3.2, 22.9, 0.16, 0.16), "h": 6.0, "color": steel, "mat": "metal"})
	panels.append([Vector3(-2.7, 5.55, 22.9), Vector3(1.0, 0.62, 0.04), Color(0.92, 0.76, 0.24), "fabric"])
	panels.append([Vector3(-2.7, 5.55, 22.88), Vector3(0.32, 0.5, 0.02), Color(0.22, 0.2, 0.16), "fabric"])
	panels.append([Vector3(-3.2, 6.08, 22.9), Vector3(0.18, 0.18, 0.18), Color(0.86, 0.76, 0.3), "metal"])
	panels.append([Vector3(0.0, 0.08, 20.55), Vector3(5.4, 0.16, 0.55), Color(0.36, 0.27, 0.18), "dirt"])
	for bed_flower: Array in [[-2.2, 0.22, Color(0.85, 0.35, 0.3)], [-1.2, 0.24, Color(0.95, 0.8, 0.25)],
			[-0.2, 0.22, Color(0.85, 0.45, 0.75)], [0.8, 0.24, Color(0.95, 0.6, 0.2)],
			[1.8, 0.22, Color(0.9, 0.9, 0.85)]]:
		panels.append([Vector3(float(bed_flower[0]), float(bed_flower[1]), 20.55),
			Vector3(0.18, 0.18, 0.18), bed_flower[2], "grass"])
	# Two more posters on the cafeteria's north wall.
	for caf_poster: Array in [[-15.8, Color(0.8, 0.7, 0.45), 1.3], [-4.4, Color(0.5, 0.66, 0.78), 1.4]]:
		panels.append([Vector3(float(caf_poster[0]), 2.25, 4.23), Vector3(float(caf_poster[2]), 0.9, 0.04),
			frame, "wood"])
		panels.append([Vector3(float(caf_poster[0]), 2.25, 4.26), Vector3(float(caf_poster[2]) - 0.16, 0.74, 0.02),
			caf_poster[1]])

	# More hallway/student-life detail on the long blank wall stretches.
	for art_h: Array in [[-6.3, 2.1, Color(0.45, 0.6, 0.75)], [-4.1, 2.35, Color(0.75, 0.55, 0.35)],
			[-12.0, 2.2, Color(0.55, 0.72, 0.5)]]:
		panels.append([Vector3(float(art_h[0]), float(art_h[1]), -3.76), Vector3(1.2, 0.85, 0.04), frame, "wood"])
		panels.append([Vector3(float(art_h[0]), float(art_h[1]), -3.73), Vector3(1.0, 0.65, 0.02), art_h[2]])
	# Toilet mirrors over the sinks, and the nurse's eye chart.
	for ox2: float in [0.0, 24.4]:
		for mz2: float in [-3.3, -2.5, -1.7]:
			panels.append([Vector3(-16.62 + ox2, 1.65, mz2), Vector3(0.02, 0.7, 0.55), Color(0.7, 0.8, 0.86), "mirror", Vector3(-1, 0, 0)])
		# tiled wall behind the stalls (it also keeps auto wall decor out of the toilets)
		panels.append([Vector3(-20.2 + ox2, 1.25, -3.785), Vector3(7.2, 2.3, 0.02), Color(0.78, 0.84, 0.86), "tile"])
	panels.append([Vector3(-13.38, 1.9, -0.8), Vector3(0.02, 0.9, 0.6), Color(0.95, 0.95, 0.92), "painted"])
	for eye_i in 4:
		panels.append([Vector3(-13.36, 2.2 - float(eye_i) * 0.17, -0.8), Vector3(0.01, 0.08, 0.36 - float(eye_i) * 0.07), Color(0.12, 0.12, 0.12)])
	# Pigeon holes (copy room, workroom): a grid of slots with a few papers, and the meeting
	# room whiteboard.
	for ph: Array in [[21.0, -19.19, 2.4, 1.0], [16.0, -9.24, 3.0, -1.0]]:
		var phx: float = float(ph[0])
		var phz: float = float(ph[1])
		var phw: float = float(ph[2])
		for pr in 4:
			panels.append([Vector3(phx, 0.45 + float(pr) * 0.4, phz), Vector3(phw, 0.03, 0.03), Color(0.4, 0.3, 0.2), "wood"])
		for pc in int(phw / 0.4) + 1:
			panels.append([Vector3(phx - phw * 0.5 + float(pc) * 0.4, 1.0, phz), Vector3(0.03, 1.6, 0.03), Color(0.4, 0.3, 0.2), "wood"])
		for pp in 5:
			panels.append([Vector3(phx - phw * 0.5 + 0.2 + float((pp * 3) % int(phw / 0.4)) * 0.4, 0.6 + float(pp % 3) * 0.4, phz - 0.01 * float(ph[3])),
				Vector3(0.24, 0.05, 0.02), Color(0.95, 0.95, 0.9)])
	panels.append([Vector3(18.62, 1.6, -9.9), Vector3(0.03, 1.0, 2.0), Color(0.55, 0.57, 0.6), "metal"])
	panels.append([Vector3(18.64, 1.6, -9.9), Vector3(0.02, 0.9, 1.9), chalk])
	# Staff west wall: a menu board and a recipe shelf above the lockers.
	panels.append([Vector3(8.24, 2.15, -17.0), Vector3(0.03, 1.15, 2.4), Color(0.32, 0.24, 0.16), "wood"])
	panels.append([Vector3(8.26, 2.15, -17.0), Vector3(0.02, 0.98, 2.2), Color(0.6, 0.52, 0.38), "painted"])
	for menu_line in 3:
		panels.append([Vector3(8.275, 2.42 - float(menu_line) * 0.26, -17.0), Vector3(0.01, 0.04, 1.7),
			Color(0.9, 0.88, 0.8), "painted"])
	panels.append([Vector3(8.24, 1.65, -11.0), Vector3(0.03, 0.7, 1.8), Color(0.45, 0.32, 0.2), "wood"])
	panels.append([Vector3(8.26, 1.85, -11.0), Vector3(0.02, 0.18, 1.65), Color(0.6, 0.5, 0.36), "wood"])


	# --- Windows: the school's own windows are real openings (the shell segments above keep
	# collision); the one interior divider window stays glazed decor.
	windows = [
		[Vector3(-22.0, 3.25, -19.7), Vector3(2.8, 0.9, 0.06), 0.0, true],
		[Vector3(-16.0, 3.25, -19.7), Vector3(2.4, 0.9, 0.06), 0.0, true],
		[Vector3(-9.5, 3.25, -19.7), Vector3(2.6, 0.9, 0.06), 0.0, true],
		[Vector3(-23.7, 3.25, -17.9), Vector3(3.0, 0.9, 0.06), 90.0, true],
		[Vector3(-23.7, 3.25, -8.0), Vector3(3.0, 0.9, 0.06), 90.0, true],
		[Vector3(-6.5, 3.25, -19.7), Vector3(2.4, 0.9, 0.06), 0.0, true],
		[Vector3(0.0, 3.25, -19.7), Vector3(2.4, 0.9, 0.06), 0.0, true],
		[Vector3(6.0, 3.25, -19.7), Vector3(2.4, 0.9, 0.06), 0.0, true],
		[Vector3(7.7, 3.25, -17.9), Vector3(2.6, 0.9, 0.06), 270.0],
		[Vector3(11.5, 3.25, -19.7), Vector3(3.0, 0.9, 0.06), 0.0, true],
		[Vector3(21.2, 3.25, -19.7), Vector3(3.2, 0.9, 0.06), 0.0, true],
		[Vector3(23.7, 3.25, -12.0), Vector3(3.2, 0.9, 0.06), 270.0, true],
		[Vector3(-23.7, 3.25, 17.0), Vector3(3.2, 0.9, 0.06), 90.0, true],
		[Vector3(-20.9, 3.25, 19.7), Vector3(2.6, 0.9, 0.06), 180.0, true],
		[Vector3(-16.1, 3.25, 19.7), Vector3(2.6, 0.9, 0.06), 180.0, true],
		[Vector3(-6.0, 3.25, 19.7), Vector3(3.4, 0.9, 0.06), 180.0, true],
		[Vector3(5.0, 3.25, 19.7), Vector3(3.0, 0.9, 0.06), 180.0, true],
		[Vector3(15.0, 3.25, 19.7), Vector3(3.0, 0.9, 0.06), 180.0, true],
		[Vector3(23.7, 3.25, 8.0), Vector3(3.0, 0.9, 0.06), 270.0, true],
		[Vector3(23.7, 3.25, 15.0), Vector3(3.0, 0.9, 0.06), 270.0, true],
	]
	# Gym roof trusses (they meet the ceiling bands and skylight frames).
	for bz: float in [6.0, 9.5, 13.0, 16.5, 19.0]:
		beams.append([Vector3(11.5, 3.95, bz), Vector3(25.0, 0.22, 0.22), Color(0.3, 0.33, 0.35)])

	# --- Floor paint: hallway guide line and thresholds, cafeteria queue line and
	# crosswalk, gym court lines and free-throw lanes.
	marks.append([Rect2(-23.6, 2.14, 47.2, 0.12), Color(0.24, 0.42, 0.68)])
	marks.append([Rect2(-16.2, -4.12, 2.4, 0.24), Color(0.86, 0.76, 0.3)])
	marks.append([Rect2(-2.2, -4.12, 2.4, 0.24), Color(0.86, 0.76, 0.3)])
	marks.append([Rect2(11.8, -4.12, 2.4, 0.24), Color(0.86, 0.76, 0.3)])
	marks.append([Rect2(-14.2, 3.88, 2.4, 0.24), Color(0.86, 0.76, 0.3)])
	marks.append([Rect2(1.8, 3.88, 2.4, 0.24), Color(0.86, 0.76, 0.3)])
	marks.append([Rect2(23.88, -2.0, 0.24, 4.0), Color(0.86, 0.76, 0.3)])
	marks.append([Rect2(-14.2, 20.3, 2.4, 0.24), Color(0.86, 0.76, 0.3)])
	marks.append([Rect2(-16.9, 6.0, 0.12, 6.0), Color(0.9, 0.78, 0.28)])
	marks.append([Rect2(-17.6, 5.9, 0.82, 0.12), Color(0.9, 0.78, 0.28)])
	for i in 3:
		marks.append([Rect2(24.4, -1.6 + i * 1.2, 3.4, 0.45), Color(0.9, 0.9, 0.86)])
	# Painted playground games on the south apron: hopscotch and a four-square court.
	for hop: Array in [[-13.8, 20.8, Color(0.88, 0.4, 0.3)], [-12.75, 20.8, Color(0.94, 0.78, 0.25)],
			[-13.25, 21.75, Color(0.3, 0.58, 0.9)], [-13.8, 22.7, Color(0.35, 0.65, 0.35)],
			[-12.75, 22.7, Color(0.8, 0.35, 0.65)]]:
		marks.append([Rect2(float(hop[0]), float(hop[1]), 0.85, 0.85), hop[2]])
	for quad: Array in [[9.9, 20.9, Color(0.35, 0.58, 0.88)], [10.9, 20.9, Color(0.85, 0.4, 0.32)],
			[9.9, 21.9, Color(0.35, 0.65, 0.38)], [10.9, 21.9, Color(0.9, 0.75, 0.25)]]:
		marks.append([Rect2(float(quad[0]), float(quad[1]), 0.9, 0.9), quad[2]])
	marks.append([Rect2(9.9, 21.82, 1.9, 0.06), Color(0.94, 0.94, 0.9)])
	marks.append([Rect2(10.81, 20.9, 0.06, 1.9), Color(0.94, 0.94, 0.9)])
	marks.append([Rect2(0.6, 6.0, 16.8, 0.1), Color(0.92, 0.92, 0.88)])
	marks.append([Rect2(0.6, 15.9, 16.8, 0.1), Color(0.92, 0.92, 0.88)])
	marks.append([Rect2(0.6, 6.0, 0.1, 10.0), Color(0.92, 0.92, 0.88)])
	marks.append([Rect2(17.3, 6.0, 0.1, 10.0), Color(0.92, 0.92, 0.88)])
	marks.append([Rect2(8.94, 6.0, 0.12, 10.0), Color(0.92, 0.92, 0.88)])
	marks.append([Rect2(0.6, 9.4, 3.0, 0.1), Color(0.92, 0.92, 0.88)])
	marks.append([Rect2(14.4, 9.4, 3.0, 0.1), Color(0.92, 0.92, 0.88)])

	# --- Ceiling lights -----------------------------------------------------------------
	hang = [
		[Vector3(-12.0, 3.1, -16.0), Color(1.0, 0.95, 0.84), 9.0, 1.4],
		[Vector3(-18.0, 3.1, -16.0), Color(1.0, 0.95, 0.84), 9.0, 1.4],
		[Vector3(-11.0, 3.1, -7.6), Color(1.0, 0.95, 0.84), 8.0, 1.2],
		[Vector3(-18.6, 3.1, -7.6), Color(0.95, 0.97, 1.0), 9.0, 1.3],
		[Vector3(-22.2, 3.1, -7.6), Color(0.95, 0.97, 1.0), 8.0, 1.2],
		[Vector3(-4.0, 3.1, -16.0), Color(1.0, 0.95, 0.84), 9.0, 1.4],
		[Vector3(2.0, 3.1, -16.0), Color(1.0, 0.95, 0.84), 9.0, 1.4],
		[Vector3(-4.0, 3.1, -8.0), Color(1.0, 0.95, 0.84), 9.0, 1.4],
		[Vector3(2.0, 3.1, -8.0), Color(1.0, 0.95, 0.84), 9.0, 1.4],
		[Vector3(5.6, 3.1, -7.5), Color(1.0, 0.95, 0.84), 8.0, 1.2],
		[Vector3(11.0, 3.1, -17.0), Color(1.0, 0.93, 0.8), 9.0, 1.4],
		[Vector3(15.6, 3.1, -14.0), Color(1.0, 0.93, 0.8), 9.0, 1.4],
		[Vector3(10.6, 3.1, -7.0), Color(1.0, 0.95, 0.88), 8.0, 1.2],
		[Vector3(15.8, 3.1, -7.0), Color(1.0, 0.95, 0.88), 8.0, 1.2],
		[Vector3(21.2, 3.1, -17.2), Color(0.95, 0.97, 1.0), 7.0, 1.1],
		[Vector3(21.2, 3.1, -11.2), Color(1.0, 0.95, 0.88), 7.0, 1.1],
		[Vector3(-21.0, 3.1, 2.2), Color(0.9, 0.94, 1.0), 9.0, 1.3],
		[Vector3(-14.0, 3.1, 2.2), Color(0.9, 0.94, 1.0), 9.0, 1.3],
		[Vector3(-7.0, 3.1, 2.2), Color(0.9, 0.94, 1.0), 9.0, 1.3],
		[Vector3(0.0, 3.1, 2.2), Color(0.9, 0.94, 1.0), 9.0, 1.3],
		[Vector3(7.0, 3.1, 2.2), Color(0.9, 0.94, 1.0), 9.0, 1.3],
		[Vector3(14.0, 3.1, 2.2), Color(0.9, 0.94, 1.0), 9.0, 1.3],
		[Vector3(21.5, 3.1, 0.0), Color(0.9, 0.94, 1.0), 9.0, 1.3],
		[Vector3(-15.0, 3.1, 8.5), Color(1.0, 0.93, 0.82), 9.0, 1.4],
		[Vector3(-8.0, 3.1, 8.5), Color(1.0, 0.93, 0.82), 9.0, 1.4],
		[Vector3(-15.0, 3.1, 14.6), Color(1.0, 0.93, 0.82), 9.0, 1.4],
		[Vector3(-8.0, 3.1, 14.6), Color(1.0, 0.93, 0.82), 9.0, 1.4],
		[Vector3(4.0, 3.3, 8.0), Color(1.0, 0.9, 0.76), 10.0, 1.5],
		[Vector3(12.0, 3.3, 8.0), Color(1.0, 0.9, 0.76), 10.0, 1.5],
		[Vector3(21.5, 3.1, 7.2), Color(0.95, 0.97, 1.0), 7.0, 1.1],
		[Vector3(4.0, 3.3, 15.0), Color(1.0, 0.9, 0.76), 10.0, 1.5],
		[Vector3(12.0, 3.3, 15.0), Color(1.0, 0.9, 0.76), 10.0, 1.5],
		[Vector3(21.5, 3.1, 15.0), Color(0.95, 0.97, 1.0), 7.0, 1.1],
		[Vector3(16.5, 3.3, 11.5), Color(1.0, 0.9, 0.76), 10.0, 1.5],
	]

	# --- Signs --------------------------------------------------------------------------
	signs = [
		[Vector3(-15.0, 3.3, -4.24), 180.0, "HALLWAY", 2.2, Color(0.18, 0.26, 0.4)],
		[Vector3(-15.0, 3.3, -10.78), 0.0, "CLASSROOM A", 2.4, Color(0.18, 0.3, 0.48)],
		[Vector3(-16.18, 3.3, -7.6), 90.0, "COMPUTERS", 1.8, Color(0.2, 0.24, 0.32)],
		[Vector3(-13.82, 3.3, -7.6), 270.0, "LOST PROPERTY", 2.0, Color(0.45, 0.3, 0.15)],
		[Vector3(-19.78, 3.3, -18.0), 90.0, "BOOK STORE", 1.8, Color(0.3, 0.22, 0.15)],
		[Vector3(-22.0, 3.3, -10.78), 0.0, "SUPPLIES", 1.6, Color(0.3, 0.3, 0.32)],
		[Vector3(-1.0, 3.3, -4.24), 180.0, "HALLWAY", 2.2, Color(0.18, 0.26, 0.4)],
		[Vector3(-1.0, 3.3, -10.78), 0.0, "CLASSROOM B", 2.4, Color(0.18, 0.36, 0.38)],
		[Vector3(-2.18, 3.3, -7.6), 90.0, "MUSIC", 1.4, Color(0.42, 0.2, 0.3)],
		[Vector3(0.18, 3.3, -7.6), 270.0, "LIBRARY", 1.6, Color(0.2, 0.32, 0.22)],
		[Vector3(3.78, 3.3, -18.0), 270.0, "ART STORE", 1.6, Color(0.5, 0.3, 0.15)],
		[Vector3(6.0, 3.3, -10.78), 0.0, "SCIENCE", 1.6, Color(0.15, 0.3, 0.45)],
		[Vector3(13.0, 3.3, -4.24), 180.0, "STAFF ROOM", 2.6, Color(0.32, 0.24, 0.16)],
		[Vector3(-13.0, 3.3, 4.24), 0.0, "CAFETERIA", 2.6, Color(0.32, 0.24, 0.16)],
		[Vector3(3.0, 3.3, 4.24), 0.0, "GYM", 2.0, Color(0.18, 0.28, 0.42)],
		[Vector3(-15.0, 3.3, 0.62), 0.0, "CLASSROOM A", 2.8, Color(0.18, 0.3, 0.48)],
		[Vector3(-20.0, 3.3, 0.62), 0.0, "GIRLS", 1.4, Color(0.5, 0.22, 0.32)],
		[Vector3(-11.0, 3.3, 0.62), 0.0, "NURSE", 1.4, Color(0.6, 0.18, 0.18)],
		[Vector3(-5.0, 3.3, 0.62), 0.0, "HEAD TEACHER", 2.0, Color(0.3, 0.22, 0.15)],
		[Vector3(4.4, 3.3, 0.62), 0.0, "BOYS", 1.4, Color(0.2, 0.3, 0.5)],
		[Vector3(9.8, 3.3, 0.62), 0.0, "JANITOR", 1.6, Color(0.3, 0.3, 0.32)],
		[Vector3(19.22, 3.3, -1.8), 90.0, "OFFICE", 1.6, Color(0.18, 0.26, 0.4)],
		[Vector3(-1.0, 3.3, 0.62), 0.0, "CLASSROOM B", 2.8, Color(0.18, 0.36, 0.38)],
		[Vector3(13.0, 3.3, 0.62), 0.0, "STAFF ROOM", 2.6, Color(0.32, 0.24, 0.16)],
		[Vector3(13.2, 3.3, -9.78), 0.0, "STAFF ROOM", 2.2, Color(0.32, 0.24, 0.16)],
		[Vector3(18.18, 3.3, -17.2), 270.0, "COPY ROOM", 1.8, Color(0.25, 0.25, 0.28)],
		[Vector3(18.18, 3.3, -12.2), 270.0, "MEETING", 1.8, Color(0.25, 0.25, 0.28)],
		[Vector3(18.18, 3.3, -6.0), 270.0, "STORE", 1.4, Color(0.25, 0.25, 0.28)],
		[Vector3(-13.0, 3.3, 3.72), 180.0, "CAFETERIA", 2.6, Color(0.32, 0.24, 0.16)],
		[Vector3(3.0, 3.3, 3.72), 180.0, "GYM", 2.0, Color(0.18, 0.28, 0.42)],
		[Vector3(-13.0, 3.3, 20.24), 0.0, "CAFETERIA", 2.6, Color(0.32, 0.24, 0.16)],
		[Vector3(7.9, 3.3, 20.24), 0.0, "GYM", 2.0, Color(0.18, 0.28, 0.42)],
		[Vector3(-13.0, 3.3, 19.72), 180.0, "TO YARD", 2.0, Color(0.24, 0.32, 0.2)],
		[Vector3(23.72, 3.25, 0.0), 270.0, "MAIN ENTRANCE", 2.8, Color(0.18, 0.26, 0.4)],
		[Vector3(26.0, 3.18, 2.26), 0.0, "HIDEWELL SCHOOL", 3.6, Color(0.14, 0.22, 0.34)],
		[Vector3(9.0, 3.15, 4.28), 0.0, "HOME  0  -  0  GUEST", 4.6, Color(0.1, 0.12, 0.14)],
		[Vector3(18.78, 3.3, 7.0), 270.0, "PE STORE", 1.8, Color(0.18, 0.28, 0.42)],
		[Vector3(18.78, 3.3, 13.5), 270.0, "CHANGING", 1.8, Color(0.18, 0.28, 0.42)],
		[Vector3(-17.78, 3.45, 9.0), 90.0, "LUNCH", 2.2, Color(0.35, 0.24, 0.16)],
		[Vector3(-17.78, 3.3, 13.0), 90.0, "KITCHEN", 1.6, Color(0.3, 0.3, 0.32)],
		[Vector3(-17.78, 3.3, 17.5), 90.0, "PANTRY", 1.6, Color(0.3, 0.3, 0.32)],
		[Vector3(22.95, 3.3, -3.72), 0.0, "TROPHIES", 1.8, Color(0.3, 0.24, 0.15)],
		[Vector3(0.0, 3.3, 20.24), 0.0, "HIDEWELL SCHOOL", 4.6, Color(0.14, 0.22, 0.34)],
		[Vector3(0.0, 1.78, 20.3), 0.0, "HOME OF THE CHAMELEONS", 3.2, Color(0.12, 0.3, 0.2)],
		[Vector3(29.42, 1.75, 0.0), 90.0, "HIDEWELL SCHOOL", 4.6, Color(0.14, 0.22, 0.34)],
	]

	# --- Beyond the boundary: a wide grass surround, a street with parked cars, simple
	# neighbouring houses and trees, all visual-only so the map edge never opens onto nothing.
	panels.append([Vector3(0, -0.58, 0), Vector3(190, 1.0, 190), Color(0.32, 0.43, 0.26), "grass"])
	panels.append([Vector3(41.0, -0.31, 0), Vector3(12.0, 0.6, 150), Color(0.33, 0.34, 0.35), "asphalt"])
	panels.append([Vector3(34.2, -0.30, 0), Vector3(2.4, 0.6, 150), Color(0.6, 0.61, 0.58), "concrete"])
	panels.append([Vector3(47.8, -0.30, 0), Vector3(2.4, 0.6, 150), Color(0.6, 0.61, 0.58), "concrete"])
	for dash_z: float in [-60.0, -52.0, -44.0, -36.0, -28.0, -20.0, -12.0, -4.0, 4.0,
			12.0, 20.0, 28.0, 36.0, 44.0, 52.0, 60.0]:
		panels.append([Vector3(41.0, 0.0, dash_z), Vector3(0.18, 0.02, 3.4), Color(0.85, 0.83, 0.72), "painted"])
	var house_cols: Array[Color] = [Color(0.8, 0.72, 0.6), Color(0.74, 0.66, 0.58), Color(0.67, 0.72, 0.72),
		Color(0.82, 0.76, 0.66), Color(0.72, 0.64, 0.58)]
	for hi in 7:
		var hz := -45.0 + float(hi) * 15.0
		var hx := 55.0 + float(hi % 2) * 4.0
		var hcol: Color = house_cols[hi % house_cols.size()]
		panels.append([Vector3(hx, 4.1, hz), Vector3(9.0, 8.2, 9.0), hcol, "plaster"])
		panels.append([Vector3(hx, 8.55, hz), Vector3(9.8, 0.7, 9.8), Color(0.32, 0.26, 0.22), "painted_metal"])
		panels.append([Vector3(hx - 4.53, 2.6, hz - 2.4), Vector3(0.06, 1.3, 2.3),
			Color(0.55, 0.72, 0.88, 0.6), "glass"])
		panels.append([Vector3(hx - 4.53, 2.6, hz + 2.4), Vector3(0.06, 1.3, 2.3),
			Color(0.55, 0.72, 0.88, 0.6), "glass"])
		panels.append([Vector3(hx - 4.53, 6.2, hz - 2.4), Vector3(0.06, 1.1, 2.3),
			Color(0.55, 0.72, 0.88, 0.6), "glass"])
		panels.append([Vector3(hx - 4.53, 6.2, hz + 2.4), Vector3(0.06, 1.1, 2.3),
			Color(0.55, 0.72, 0.88, 0.6), "glass"])
		panels.append([Vector3(hx - 4.56, 4.4, hz), Vector3(0.05, 3.0, 0.14), Color(0.28, 0.3, 0.32), "painted_metal"])
		panels.append([Vector3(hx - 4.56, 1.15, hz), Vector3(0.06, 2.3, 1.2), Color(0.32, 0.23, 0.17), "wood"])
		panels.append([Vector3(hx - 4.56, 1.45, hz), Vector3(0.05, 0.6, 0.18), Color(0.55, 0.4, 0.25), "metal"])
	for hi2 in 5:
		var hx2 := -36.0 + float(hi2) * 18.0
		panels.append([Vector3(hx2, 2.3, -44.0), Vector3(10.0, 4.6, 8.0),
			house_cols[(hi2 + 2) % house_cols.size()], "plaster"])
		panels.append([Vector3(hx2, 4.9, -44.0), Vector3(10.8, 0.65, 8.8), Color(0.34, 0.28, 0.24), "painted_metal"])
		for nw: float in [-2.8, 0.0, 2.8]:
			panels.append([Vector3(hx2 + nw, 2.2, -39.97), Vector3(1.7, 1.0, 0.05),
				Color(0.55, 0.72, 0.88, 0.6), "glass"])
		panels.append([Vector3(hx2, 2.1, 44.0), Vector3(9.0, 4.2, 7.0),
			house_cols[(hi2 + 3) % house_cols.size()], "plaster"])
		panels.append([Vector3(hx2, 4.55, 44.0), Vector3(9.8, 0.6, 7.8), Color(0.34, 0.28, 0.24), "painted_metal"])
		for sw: float in [-2.4, 0.0, 2.4]:
			panels.append([Vector3(hx2 + sw, 2.0, 40.53), Vector3(1.5, 0.95, 0.05),
				Color(0.55, 0.72, 0.88, 0.6), "glass"])
	for wz2 in 4:
		panels.append([Vector3(-46.0, 2.45, -28.0 + float(wz2) * 18.0), Vector3(8.0, 4.9, 10.0),
			house_cols[(wz2 + 1) % house_cols.size()], "plaster"])
		panels.append([Vector3(-46.0, 5.15, -28.0 + float(wz2) * 18.0), Vector3(8.8, 0.65, 10.8),
			Color(0.34, 0.28, 0.24), "painted_metal"])
		for ww: float in [-3.0, 0.0, 3.0]:
			panels.append([Vector3(-41.97, 2.2, -28.0 + float(wz2) * 18.0 + ww), Vector3(0.05, 1.0, 1.7),
				Color(0.55, 0.72, 0.88, 0.6), "glass"])
	for car_z: float in [-34.0, -18.0, -2.0, 14.0, 30.0]:
		dressing.append([id_car, Vector3(38.2, 0, car_z), 90])
	dressing.append([id_car, Vector3(44.2, 0, -10.0), 270])
	dressing.append([id_car, Vector3(44.2, 0, 22.0), 270])
	# A freestanding school sign by the entrance canopy, outside the fence.
	panels.append([Vector3(29.35, 1.75, 0.0), Vector3(0.12, 1.1, 5.0), Color(0.86, 0.84, 0.78), "painted"])
	for sign_z: float in [-2.4, 2.4]:
		panels.append([Vector3(29.35, 1.1, sign_z), Vector3(0.14, 2.2, 0.14), Color(0.22, 0.24, 0.26), "painted_metal"])
	panels.append([Vector3(29.4, -0.28, 0.0), Vector3(2.6, 0.6, 70.0), Color(0.6, 0.61, 0.58), "concrete"])
	for hedge_z: float in [-19.0, -6.0, 7.0, 19.0]:
		panels.append([Vector3(29.0, 0.37, hedge_z), Vector3(0.7, 0.9, 5.4), Color(0.28, 0.48, 0.27), "grass"])
	# Porch lights over the yard doors (fixtures sit outside the walls).
	for porch: Array in [[-13.0, 20.27], [10.0, 20.27]]:
		panels.append([Vector3(float(porch[0]), 2.95, float(porch[1])), Vector3(0.2, 0.3, 0.14),
			Color(0.2, 0.22, 0.24), "painted_metal"])

	var ceiling_lights: Array = [
		[Vector3(-10.5, 3.95, -5.4), warm, 7.0, 1.0],
		[Vector3(-15.5, 3.95, -18.4), warm, 7.0, 1.0],
		[Vector3(-22.0, 3.95, -17.8), warm, 6.0, 0.9],
		[Vector3(-22.0, 3.95, -13.3), warm, 6.0, 0.9],
		[Vector3(-15.0, 3.95, -7.6), warm, 6.0, 0.9],
		[Vector3(-6.0, 3.95, -8.2), warm, 7.0, 1.0],
		[Vector3(4.5, 3.95, -18.4), warm, 7.0, 1.0],
		[Vector3(6.0, 3.95, -13.3), warm, 6.0, 0.9],
		[Vector3(-1.0, 3.95, -7.6), warm, 6.0, 0.9],
		[Vector3(12.0, 3.95, -18.4), warm, 7.0, 1.0],
		[Vector3(21.2, 3.95, -6.0), Color(1.0, 0.9, 0.75), 5.0, 0.8],
		[Vector3(-21.0, 3.95, 9.0), warm, 8.0, 1.2],
		[Vector3(-21.0, 3.95, 17.2), warm, 6.0, 0.9],
		[Vector3(-3.0, 3.95, 7.0), warm, 7.0, 1.0],
		[Vector3(-3.0, 3.95, 16.0), warm, 7.0, 1.0],
		[Vector3(7.5, 3.95, 6.0), cool, 9.0, 1.4],
		[Vector3(18.0, 3.95, 17.5), cool, 9.0, 1.4],
		[Vector3(26.0, 3.5, 0.0), warm, 5.0, 1.0],
		[Vector3(-20.2, 3.95, -1.8), cool, 6.0, 0.9],
		[Vector3(4.2, 3.95, -1.8), cool, 6.0, 0.9],
		[Vector3(-10.8, 3.95, -1.8), warm, 6.0, 0.9],
		[Vector3(-5.2, 3.95, -1.8), warm, 6.0, 0.9],
		[Vector3(9.8, 3.95, -1.8), warm, 5.0, 0.8],
		[Vector3(13.0, 3.95, -1.8), warm, 5.0, 0.8],
		[Vector3(16.7, 3.95, -1.8), warm, 6.0, 0.9],
	]
	var lights: Array = [
		[Vector3(18.0, 2.9, 10.0), Color(0.35, 0.6, 1.0), 5.0],
		[Vector3(-0.2, 2.9, 10.0), Color(1.0, 0.4, 0.3), 5.0],
		[Vector3(-18.0, 2.4, 9.0), Color(1.0, 0.72, 0.42), 5.0],
		[Vector3(15.9, 2.6, -18.9), Color(1.0, 0.82, 0.55), 4.5],
		[Vector3(8.9, 2.5, -12.0), Color(0.45, 0.7, 1.0), 4.0],
		[Vector3(4.0, 1.6, -6.72), Color(1.0, 0.85, 0.62), 3.4],
		[Vector3(22.95, 2.35, -3.3), Color(1.0, 0.88, 0.68), 3.2],
		[Vector3(26.9, 2.6, -8.0), Color(1.0, 0.86, 0.6), 7.0, 1.1],
		[Vector3(26.9, 2.6, 8.0), Color(1.0, 0.86, 0.6), 7.0, 1.1],
		[Vector3(-26.9, 2.6, -8.0), Color(1.0, 0.86, 0.6), 7.0, 1.1],
		[Vector3(-26.9, 2.6, 8.0), Color(1.0, 0.86, 0.6), 7.0, 1.1],
		[Vector3(-20.0, 2.6, 26.9), Color(1.0, 0.86, 0.6), 7.0, 1.1],
		[Vector3(20.0, 2.6, 26.9), Color(1.0, 0.86, 0.6), 7.0, 1.1],
		[Vector3(-12.8, 2.6, 26.9), Color(1.0, 0.86, 0.6), 8.0, 1.1],
		[Vector3(-2.0, 2.6, 26.9), Color(1.0, 0.86, 0.6), 8.0, 1.1],
		[Vector3(12.8, 2.6, 26.9), Color(1.0, 0.86, 0.6), 8.0, 1.1],
		[Vector3(-20.0, 2.6, -26.9), Color(1.0, 0.86, 0.6), 7.0, 1.0],
		[Vector3(20.0, 2.6, -26.9), Color(1.0, 0.86, 0.6), 7.0, 1.0],
		[Vector3(-13.0, 2.9, 20.45), Color(1.0, 0.82, 0.55), 6.0, 0.9],
		[Vector3(10.0, 2.9, 20.45), Color(1.0, 0.82, 0.55), 6.0, 0.9],
	]
	# --- map pass (1.19.0): gym south sideline, lobby companions, yard picnic copies (see WORKLOG)
	_put(fixed, [
		# Gym: a bench row on the south sideline facing the court (the court stays clear)
		[37, 5.0, 0.0, 16.55, 180.0], [37, 7.0, 0.0, 16.55, 180.0], [37, 9.0, 0.0, 16.55, 180.0],
		[g_sports, 4.6, 0.0, 15.95, 15.0], [g_sports, 6.4, 0.0, 15.95, -20.0], [g_sports, 8.2, 0.0, 15.9, 10.0], [g_sports, 9.6, 0.0, 15.95, -5.0],
		[bottle, 5.4, 0.0, 15.9, 0.0], [bottle, 7.5, 0.0, 15.85, 0.0], [bottle, 8.8, 0.0, 15.8, 0.0], [bottle, 10.15, 0.0, 16.2, 0.0],
		[g_water, 10.8, 0.0, 16.5, 5.0], [g_water, 11.25, 0.0, 16.5, -8.0],
		[gym_mat, 16.9, 0.0, 16.6, 0.0], [gym_mat, 16.9, 0.55, 16.6, 3.0], [ball_cart, 14.0, 0.0, 16.55, 4.0],
		# Entrance lobby: a second umbrella stand and book bag (2.5 m+ off pair 0's prop point)
		[PropLibrary.id_of("Umbrella Stand"), 23.58, 0.0, -3.04, 90.0], [book_bag, 21.7, 0.0, -2.9, 160.0],
		# Yard: a couple of lunches on the ground by the south tables
		[lunchbox, -5.9, 0.0, 25.6, 30.0], [bottle, 6.4, 0.0, 24.1, 0.0]
	])
	# --- 1.21.0: the bare corners of the yard, the gym floor, the dining hall and the staff corridor
	blocks.append({"r": Vector4(-5.6, -24.3, 3.6, 1.2), "h": 0.4, "color": Color(0.5, 0.36, 0.23), "mat": "wood", "plain": true})
	panels.append([Vector3(-5.6, 0.41, -24.3), Vector3(3.4, 0.04, 1.0), Color(0.27, 0.2, 0.14), "dirt"])
	for bx: float in [-6.9, -6.05, -5.2, -4.35]:
		bushes.append([Vector3(bx, 0.55, -24.3), 0.36])
	blocks.append({"r": Vector4(-11.4, 18.3, 2.0, 0.7), "h": 0.9, "color": Color(0.62, 0.65, 0.66), "mat": "metal"}) # tray return
	for pl: Array in [[Vector2(16.2, -22.4), 0.95, 0], [Vector2(26.6, -24.5), 1.25, 1]]: # a delivery by the bin store
		_pallet_load(blocks, panels, pl[0], float(pl[1]), int(pl[2]))
	_put(fixed, [
		# North lawn: the raised bed's pots, a PE warm-up lane
		[y_pot, -7.95, 0.0, -24.5, 0.0], [y_pot, -8.0, 0.0, -23.9, 20.0], [PropLibrary.id_of("Wheelbarrow"), -3.0, 0.0, -24.0, 60.0],
		[y_sack, -7.2, 0.0, -23.2, 12.0],
		[hurdle, 10.0, 0.0, -23.6, 90.0], [hurdle, 11.4, 0.0, -23.6, 88.0], [hurdle, 12.8, 0.0, -23.6, 93.0],
		[3, 9.0, 0.0, -22.6, 0.0], [3, 9.0, 0.0, -24.6, 0.0], [3, 13.9, 0.0, -22.6, 0.0], [3, 13.9, 0.0, -24.6, 0.0],
		[45, 14.7, 0.0, -23.9, 0.0], [y_sports, 8.1, 0.0, -23.3, 25.0],
		# West strip: a bench between the trees
		[y_bench, -26.95, 0.0, -12.6, 90.0], [6, -26.95, 0.0, -11.2, 5.0], [book_bag, -26.2, 0.0, -13.2, 30.0], [45, -25.5, 0.0, -12.0, 0.0],
		[y_bench, -26.95, 0.0, 9.3, 90.0], [book_bag, -26.3, 0.0, 10.1, -20.0],
		# South-east lawn: a picnic table with lunch, bags and a scooter
		[39, 22.4, 0.0, 23.5, 8.0], [46, 22.05, 0.79, 23.35, 12.0], [lunchbox, 22.8, 0.79, 23.7, 30.0], [bottle, 22.7, 0.79, 23.2, 0.0],
		[PropLibrary.id_of("Cooler"), 24.1, 0.0, 23.1, 80.0], [book_bag, 21.0, 0.0, 24.6, 15.0], [PropLibrary.id_of("Scooter"), 20.6, 0.0, 22.4, 40.0],
		# Gym: a dribbling slalom in the west half and two low hurdles in the east half
		[3, 3.0, 0.0, 13.6, 0.0], [3, 4.5, 0.0, 13.6, 0.0], [3, 6.0, 0.0, 13.6, 0.0], [3, 7.5, 0.0, 13.6, 0.0], [45, 2.1, 0.0, 13.3, 0.0],
		[hurdle, 12.4, 0.0, 8.0, 90.0], [hurdle, 14.2, 0.0, 8.0, 88.0], [gym_mat, 10.6, 0.0, 8.0, 90.0],
		# Dining hall: the tray return by the south wall
		[46, -12.0, 0.9, 18.3, 4.0], [46, -11.35, 0.9, 18.3, -6.0], [46, -10.8, 0.9, 18.32, 3.0], [46, -11.34, 1.1, 18.3, 9.0],
		[111, -9.95, 0.0, 18.5, 3.0], [milk, -12.85, 0.0, 18.5, 5.0],
		# Staff corridor: two waiting chairs and a paper delivery, 1.2 m clear
		[52, 12.12, 0.0, -2.5, 90.0], [52, 12.12, 0.0, -1.7, 90.0], [59, 13.93, 0.0, -3.05, 90.0], [59, 13.93, 0.38, -3.05, 80.0], [59, 13.93, 0.0, -0.5, 94.0]
	])
	_off_seats(fixed)

	return {
		"name": "School",
		"desc": "Two classroom wings (computer lab, library, music, art, science, lost property), toilets, nurse and offices off the locker hallway, a staff suite, cafeteria with kitchen, gym with PE store and changing room, and the school yard.",
		"outside_name": "School yard",
		"half": 28.0, "seed": 20261212, "wall_h": 4.2,
		# low brick wall + green railings; collision still runs to wall_h (4.2 m)
		"boundary_style": {"type": "railing", "solid": 1.0, "top": 2.4, "color": Color(0.13, 0.24, 0.17)},
		"floor_color": Color(0.4, 0.48, 0.34), "wall_color": wall,
		"floor_mat": "grass", "wall_mat": "plaster",
		"wainscot_color": Color(0.38, 0.5, 0.58), "trim_color": Color(0.14, 0.19, 0.27),
		"sky_top": Color(0.32, 0.52, 0.85), "sky_horizon": Color(0.8, 0.83, 0.88),
		"sun_rot": Vector3(-50, 35, 0), "sun_color": Color(1.0, 0.95, 0.85),
		"prop_spawn": Vector3(21.5, 1, 0.0), "hunter_spawn": Vector3(16.4, 1, -16.4),
		# Round spawns (1.18.0): a round picks one pair; props and hunters start 30 m+ apart
		# (tools/spawn_check.gd). The lobby keeps prop_spawn.
		# Default hunt time for this map (1.18.0): 130 s + 7 s per 100 decoys, +15 s for a second storey,
		# rounded to 5 s (1,010 decoys, the most rooms); the game adds 10 s per prop above 4.
		"hunt_time": 200.0,
		"spawn_pairs": [
			[Vector3(20.5, 1, 0.5), Vector3(-25.5, 1, -23.5)],
			[Vector3(-9.5, 1, 16.5), Vector3(24.5, 1, 22.5)],
			[Vector3(12.5, 1, -17.5), Vector3(-3.5, 1, 12.5)],
			[Vector3(12.5, 1, 14.5), Vector3(-21.5, 1, 12.5)],
		],
		"tints": [
			[Rect2(-20, -20, 12, 9), Color(0.6, 0.5, 0.39), "wood_floor"], # classroom A boards
			[Rect2(-24, -20, 4, 9), Color(0.72, 0.72, 0.7), "tile"], # book store + supply room
			[Rect2(-24, -11, 7.6, 7), Color(0.42, 0.46, 0.52), "carpet"], # computer lab
			[Rect2(-16.4, -11, 2.8, 7), Color(0.7, 0.72, 0.74), "tile"], # corridor A
			[Rect2(-13.6, -11, 5.6, 7), Color(0.5, 0.44, 0.36), "carpet"], # lost property
			[Rect2(-8, -20, 12, 9), Color(0.63, 0.53, 0.41), "wood_floor"], # classroom B boards
			[Rect2(4, -20, 4, 9), Color(0.74, 0.74, 0.72), "tile"], # art store + science prep
			[Rect2(-8, -11, 5.6, 7), Color(0.42, 0.3, 0.36), "carpet"], # music room
			[Rect2(-2.4, -11, 2.8, 7), Color(0.7, 0.72, 0.74), "tile"], # corridor B
			[Rect2(0.4, -11, 7.6, 7), Color(0.38, 0.44, 0.4), "carpet"], # library
			[Rect2(8, -20, 10.4, 10), Color(0.47, 0.47, 0.51), "carpet"], # staff room carpet
			[Rect2(8, -10, 10.4, 6), Color(0.42, 0.44, 0.5), "carpet"], # staff workroom
			[Rect2(18.4, -20, 5.6, 5.6), Color(0.72, 0.72, 0.7), "tile"], # copy room
			[Rect2(18.4, -14.4, 5.6, 6.4), Color(0.4, 0.34, 0.3), "carpet"], # meeting room
			[Rect2(18.4, -8, 5.6, 4), Color(0.6, 0.6, 0.58), "concrete"], # resource store
			[Rect2(-24, 0.4, 48, 3.6), Color(0.7, 0.72, 0.74), "tile"], # hallway tiles
			[Rect2(19, -4, 5, 4.4), Color(0.7, 0.72, 0.74), "tile"], # entrance lobby
			[Rect2(-24, -4, 7.6, 4.4), Color(0.78, 0.8, 0.82), "tile"], # girls' toilets
			[Rect2(0.4, -4, 7.6, 4.4), Color(0.78, 0.8, 0.82), "tile"], # boys' toilets
			[Rect2(-16.4, -4, 2.8, 4.4), Color(0.7, 0.72, 0.74), "tile"], # corridor A
			[Rect2(-2.4, -4, 2.8, 4.4), Color(0.7, 0.72, 0.74), "tile"], # corridor B
			[Rect2(-13.6, -4, 5.6, 4.4), Color(0.8, 0.82, 0.8), "tile"], # nurse
			[Rect2(-8, -4, 5.6, 4.4), Color(0.42, 0.3, 0.3), "carpet"], # head teacher
			[Rect2(8, -4, 3.6, 4.4), Color(0.6, 0.6, 0.58), "concrete"], # janitor
			[Rect2(11.6, -4, 2.8, 4.4), Color(0.5, 0.44, 0.36), "carpet"], # staff corridor
			[Rect2(14.4, -4, 4.6, 4.4), Color(0.42, 0.46, 0.52), "carpet"], # school office
			[Rect2(-18, 4, 17, 16), Color(0.66, 0.7, 0.64), "tile"], # cafeteria dining hall
			[Rect2(-24, 4, 6, 10.6), Color(0.76, 0.78, 0.76), "tile"], # kitchen
			[Rect2(-24, 14.6, 6, 5.4), Color(0.6, 0.6, 0.58), "concrete"], # pantry
			[Rect2(-1, 4, 20, 16), Color(0.64, 0.53, 0.34), "wood_floor"], # gym wood
			[Rect2(19, 4, 5, 6.4), Color(0.6, 0.6, 0.58), "concrete"], # PE store
			[Rect2(19, 10.4, 5, 9.6), Color(0.74, 0.78, 0.8), "tile"], # changing room
			[Rect2(1.4, -6.7, 3.2, 2.1), Color(0.55, 0.3, 0.28), 0.026, 0.02, "fabric"], # library rug
			[Rect2(1.0, -10.65, 3.8, 2.3), Color(0.3, 0.36, 0.5), 0.026, 0.02, "fabric"], # library table rug
			[Rect2(9.0, -13.4, 1.6, 2.0), Color(0.5, 0.38, 0.3), 0.026, 0.02, "fabric"], # staff rug
			[Rect2(20.4, -1.3, 3.0, 2.2), Color(0.28, 0.38, 0.52), 0.026, 0.02, "fabric"], # entrance mat
			[Rect2(-0.7, 6.6, 1.1, 4.4), Color(0.3, 0.45, 0.7), 0.03, 0.012, "fabric"], # blue mat, under the west hoop
			[Rect2(17.55, 8.0, 1.1, 4.2), Color(0.7, 0.3, 0.28), 0.03, 0.012, "fabric"], # red mat, under the east hoop
			[Rect2(24.2, -3.5, 3.6, 7.0), Color(0.62, 0.63, 0.6), 0.012, 0.018, "concrete"], # entrance path
			[Rect2(-14, 20.2, 28, 3.6), Color(0.62, 0.63, 0.6), 0.012, 0.018, "concrete"], # south apron
			[Rect2(24.8, 3.6, 2.6, 16.4), Color(0.6, 0.61, 0.58), 0.014, 0.018, "concrete"], # east path
		],
		"checker": [
			[Rect2(-23.8, 0.6, 47.6, 3.2), 1.5, Color(0.72, 0.73, 0.72), Color(0.58, 0.61, 0.63)],
			[Rect2(19.2, -3.8, 4.6, 4.4), 1.5, Color(0.72, 0.73, 0.72), Color(0.58, 0.61, 0.63)],
			[Rect2(-17.8, 4.3, 16.6, 15.4), 1.5, Color(0.74, 0.68, 0.56), Color(0.5, 0.44, 0.36)],
		],
		"walls": walls,
		"solids": solids,
		"platforms": platforms,
		"blocks": blocks,
		"fixed_decoys": fixed,
		"floor_marks": marks,
		"wall_panels": panels,
		"windows": windows,
		"hoops": hoops,
		"bushes": bushes,
		"trees": trees,
		"beams": beams,
		"hang_lights": hang,
		"ceiling_lights": ceiling_lights,
		"signs": signs,
		"doorways": doorways,
		"shelf_dressing": dressing,
		"night_lamps": [],
		# Decoys standing against walls (MapBuilder._wall_scatter), added in the map quality pass.
		"wall_clutter": [
		],
		"rooms": [
		],
		"room_names": [
			# out to the wall centre lines (x -24/-8/-1/8/24, z -20/-4/4/20), so standing by a wall
			# inside a room never reads "School yard"
			[Rect2(-20, -20, 12, 9), "Classroom A", -1.0, 10.0],
			[Rect2(-24, -20, 4, 4.4), "Book store", -1.0, 10.0],
			[Rect2(-24, -15.6, 4, 4.6), "Supply room", -1.0, 10.0],
			[Rect2(-24, -11, 7.6, 7), "Computer lab", -1.0, 10.0],
			[Rect2(-16.4, -11, 2.8, 11.4), "Corridor A", -1.0, 10.0],
			[Rect2(-13.6, -11, 5.6, 7), "Lost property", -1.0, 10.0],
			[Rect2(-8, -20, 12, 9), "Classroom B", -1.0, 10.0],
			[Rect2(4, -20, 4, 4.4), "Art store", -1.0, 10.0],
			[Rect2(4, -15.6, 4, 4.6), "Science prep", -1.0, 10.0],
			[Rect2(-8, -11, 5.6, 7), "Music room", -1.0, 10.0],
			[Rect2(-2.4, -11, 2.8, 11.4), "Corridor B", -1.0, 10.0],
			[Rect2(0.4, -11, 7.6, 7), "Library", -1.0, 10.0],
			[Rect2(8, -20, 10.4, 10), "Staff room", -1.0, 10.0],
			[Rect2(8, -10, 10.4, 6), "Staff workroom", -1.0, 10.0],
			[Rect2(18.4, -20, 5.6, 5.6), "Copy room", -1.0, 10.0],
			[Rect2(18.4, -14.4, 5.6, 6.4), "Meeting room", -1.0, 10.0],
			[Rect2(18.4, -8, 5.6, 4), "Resource store", -1.0, 10.0],
			[Rect2(-24, 0.4, 43, 3.6), "Hallway", -1.0, 10.0],
			[Rect2(19, -4, 5, 8), "Entrance lobby", -1.0, 10.0],
			[Rect2(-24, -4, 7.6, 4.4), "Girls' toilets", -1.0, 10.0],
			[Rect2(0.4, -4, 7.6, 4.4), "Boys' toilets", -1.0, 10.0],
			[Rect2(-13.6, -4, 5.6, 4.4), "Nurse", -1.0, 10.0],
			[Rect2(-8, -4, 5.6, 4.4), "Head teacher", -1.0, 10.0],
			[Rect2(8, -4, 3.6, 4.4), "Janitor", -1.0, 10.0],
			[Rect2(11.6, -4, 2.8, 4.4), "Staff corridor", -1.0, 10.0],
			[Rect2(14.4, -4, 4.6, 4.4), "School office", -1.0, 10.0],
			[Rect2(-18, 4, 17, 16), "Cafeteria", -1.0, 10.0],
			[Rect2(-24, 4, 6, 10.6), "Kitchen", -1.0, 10.0],
			[Rect2(-24, 14.6, 6, 5.4), "Pantry", -1.0, 10.0],
			[Rect2(-1, 4, 20, 16), "Gym", -1.0, 10.0],
			[Rect2(19, 4, 5, 6.4), "PE store", -1.0, 10.0],
			[Rect2(19, 10.4, 5, 9.6), "Changing room", -1.0, 10.0],
			[Rect2(-28, -28, 56, 56), "School yard", -1.0, 10.0],
		],
		"lights": lights,
	}

