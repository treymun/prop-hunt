class_name Scenery
extends RefCounted
## Scenery with a proper shape (1.27.0): the delivery van, skips, garden screens, lamp posts, letter box, toilet stall
## walls and electrical boxes. Until 1.26.0 these were bare boxes next to detailed props.
##
## A map asks for one with the material name "look:<name>": on a block or a solid (its collision stays the plain box it
## always was, only its picture changes) or on a wall panel [center, size, colour, "look:<name>", yaw in degrees] (no
## collision). Everything on a map goes into one mesh per surface kind. Servers build none of it.

## look -> what it is made of, for footsteps and bullet marks
const MADE_OF := {"van": "painted_metal", "skip": "painted_metal", "screen": "wood", "boards": "wood", "lamp": "metal", "lantern": "metal",
	"mailbox": "painted_metal", "stall": "painted", "fan": "metal", "switch": "painted_metal", "junction": "metal", "hidden": "painted_metal"}

const DARK := Color(0.1, 0.105, 0.115)
const RUBBER := Color(0.07, 0.07, 0.075)
const STEEL := Color(0.6, 0.62, 0.64)

static var _now: Scenery = null

var map: Node3D
var night := false
var count := 0
var _tools := {} # surface kind -> SurfaceTool
var _t := Transform3D.IDENTITY # where the thing being built stands
var _texts: Array = [] # [words, place, height of a letter, colour]


## The collector of the map being built (null on a server: nothing to look at).
static func of(map_: Node3D) -> Scenery:
	if DisplayServer.get_name() == "headless":
		return null
	if _now == null or _now.map != map_:
		_now = Scenery.new()
		_now.map = map_
	return _now


static func finish(map_: Node3D, night_: bool) -> void:
	if _now != null and _now.map == map_:
		_now.night = night_
		_now._commit()
	_now = null


## Builds look `look` in the box `center`, `size`.
func add(look: String, center: Vector3, size: Vector3, color: Color, yaw := 0.0) -> void:
	count += 1
	var floor_ := Vector3(center.x, center.y - size.y * 0.5, center.z)
	_t = Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)), floor_)
	match look:
		"van":
			_van(color)
		"skip":
			_skip(size, color)
		"screen":
			_screen(size, color)
		"boards":
			_boards(size, color)
		"lamp":
			_lamp(size.y, color, size.y > 2.75)
		"lantern":
			_lantern(color)
		"mailbox":
			_mailbox(color)
		"stall":
			_stall(size, color)
		"fan":
			_fan(size, color)
		"switch":
			_switch(size, color)
		"junction":
			_junction(size, color)


# ------------------------------------------------------------------ the things

## A delivery van, 4.4 m long and 2 m wide, its nose towards -X.
func _van(paint: Color) -> void:
	var b := 0.3 # underside
	var teal := Color(0.1, 0.36, 0.33)
	# the body, cut across every few centimetres: [x, top, half width, corner]
	var rings: Array = []
	for s: Array in [[-2.17, 0.84, 0.84, 0.1], [-2.14, 0.92, 0.9, 0.13], [-2.02, 0.99, 0.945, 0.15], [-1.75, 1.07, 0.965, 0.15], [-1.46, 1.15, 0.97, 0.15],
			[-1.4, 1.19, 0.97, 0.14], [-0.95, 1.95, 0.955, 0.15], [-0.86, 2.08, 0.955, 0.17], [-0.66, 2.2, 0.96, 0.18], [-0.35, 2.25, 0.965, 0.18],
			[1.95, 2.25, 0.965, 0.16], [2.1, 2.23, 0.955, 0.15], [2.15, 2.19, 0.93, 0.12]]:
		rings.append(_ring_x(float(s[0]), b, float(s[1]), float(s[2]), float(s[3]), 0.07))
	_loft(rings, paint, "car_paint")
	# glass: windscreen, cab side windows with a slanted front, two rear windows
	var glass := Color(0.16, 0.2, 0.23)
	var n := Vector3(-0.76, 0.45, 0).normalized()
	_slab([Vector3(-1.37, 1.245, 0.79), Vector3(-1.37, 1.245, -0.79), Vector3(-0.985, 1.895, -0.74), Vector3(-0.985, 1.895, 0.74)], n, 0.012, glass, "glass_dark")
	for sg: float in [-1.0, 1.0]:
		_slab([Vector3(-1.2, 1.25, sg * 0.965), Vector3(-0.42, 1.25, sg * 0.965), Vector3(-0.42, 1.86, sg * 0.962), Vector3(-0.86, 1.86, sg * 0.958)], Vector3(0, 0, sg), 0.012, glass, "glass_dark")
		_rbox(Vector3(-0.83, 1.56, sg * 0.975), Vector3(0.035, 0.62, 0.02), 0.004, paint, "car_paint") # the bar between the panes
	for sz: float in [-0.43, 0.43]:
		_slab([Vector3(2.15, 1.35, sz - 0.3), Vector3(2.15, 1.35, sz + 0.3), Vector3(2.15, 1.86, sz + 0.3), Vector3(2.15, 1.86, sz - 0.3)], Vector3.RIGHT, 0.012, glass, "glass_dark")
	# side: sills, rub strip, door joints, handles, the sliding door's rail, the mirror, arches and wheels
	for sg: float in [-1.0, 1.0]:
		var z := sg * 0.968
		_rbox(Vector3(0.02, 0.36, sg * 0.94), Vector3(2.1, 0.12, 0.07), 0.02, DARK, "painted")
		_rbox(Vector3(0.0, 0.72, sg * 0.975), Vector3(3.9, 0.07, 0.025), 0.01, DARK, "painted")
		for seam: Array in [[-1.28, 0.42, 1.2], [-0.36, 0.42, 2.1], [0.62, 0.42, 2.02]]:
			_box(Vector3(float(seam[0]), (float(seam[1]) + float(seam[2])) * 0.5, z), Vector3(0.014, float(seam[2]) - float(seam[1]), 0.012), DARK, "painted")
		_box(Vector3(0.95, 2.03, z), Vector3(2.0, 0.03, 0.02), DARK, "painted")
		for hx: float in [-0.5, -0.22]:
			_rbox(Vector3(hx, 1.06, sg * 0.985), Vector3(0.16, 0.035, 0.035), 0.012, DARK, "painted")
		_tube(Vector3(-1.1, 1.3, sg * 0.95), Vector3(-1.14, 1.36, sg * 1.08), 0.016, 0.016, DARK, "painted", 8)
		_rbox(Vector3(-1.13, 1.42, sg * 1.11), Vector3(0.09, 0.27, 0.15), 0.035, DARK, "painted")
		_box(Vector3(-1.084, 1.42, sg * 1.11), Vector3(0.004, 0.22, 0.11), Color(0.5, 0.56, 0.6), "car_paint")
		_rbox(Vector3(-1.92, 0.86, sg * 0.952), Vector3(0.1, 0.05, 0.02), 0.008, Color(0.9, 0.45, 0.08), "car_paint")
		for wx: float in [-1.42, 1.42]:
			_arch(Vector3(wx, 0.35, sg * 0.955), 0.43, sg, 0.02)
			_wheel(Vector3(wx, 0.33, sg * 0.85), 0.33, 0.2, sg)
		# the firm's colours: a broad stripe and its name
		_slab([Vector3(0.7, 0.82, z), Vector3(2.02, 0.82, z), Vector3(2.02, 1.02, z), Vector3(0.7, 1.02, z)], Vector3(0, 0, sg), 0.004, teal, "car_paint")
		_slab([Vector3(-0.3, 0.82, z), Vector3(0.56, 0.82, z), Vector3(0.56, 1.02, z), Vector3(-0.3, 1.02, z)], Vector3(0, 0, sg), 0.004, teal, "car_paint")
		_words("FRESH", Vector3(0.72 - 0.6 * sg, 1.45, sg * 0.985), 0.0 if sg > 0 else 180.0, 0.34, teal)
		_words("FOODS", Vector3(0.72 + 0.6 * sg, 1.45, sg * 0.985), 0.0 if sg > 0 else 180.0, 0.34, teal)
	# front: bumper, grille with slats, lamps, wipers, badge and number plate
	_rbox(Vector3(-2.14, 0.46, 0), Vector3(0.16, 0.26, 1.86), 0.05, DARK, "painted")
	_rbox(Vector3(-2.165, 0.72, 0), Vector3(0.03, 0.14, 0.96), 0.01, DARK, "painted")
	for i in 3:
		_box(Vector3(-2.183, 0.68 + float(i) * 0.04, 0), Vector3(0.008, 0.012, 0.92), STEEL, "metal")
	_cyl(Vector3(-2.178, 0.82, 0), Vector3(-2.192, 0.82, 0), 0.04, 0.04, STEEL, "metal", 16)
	for sg: float in [-1.0, 1.0]:
		_rbox(Vector3(-2.16, 0.75, sg * 0.67), Vector3(0.05, 0.16, 0.27), 0.02, DARK, "painted")
		_rbox(Vector3(-2.175, 0.75, sg * 0.67), Vector3(0.034, 0.12, 0.22), 0.015, Color(0.95, 0.96, 1.0), "lit" if night else "car_paint")
		_tube(Vector3(-1.385, 1.235, sg * 0.1), Vector3(-1.185, 1.585, sg * 0.1 + 0.46 * sg), 0.008, 0.006, DARK, "painted", 6)
	# back: doors, hinges, handle, step, lamps, plate
	_box(Vector3(2.152, 1.25, 0), Vector3(0.012, 1.7, 0.014), DARK, "painted")
	_rbox(Vector3(2.165, 1.1, 0.09), Vector3(0.03, 0.2, 0.05), 0.01, DARK, "painted")
	_rbox(Vector3(2.15, 0.4, 0), Vector3(0.12, 0.16, 1.82), 0.04, DARK, "painted")
	for sg: float in [-1.0, 1.0]:
		_rbox(Vector3(2.13, 0.95, sg * 0.87), Vector3(0.07, 0.42, 0.1), 0.02, Color(0.62, 0.05, 0.04), "lit_red" if night else "car_paint")
		for hy: float in [0.7, 1.25, 1.95]:
			_rbox(Vector3(2.15, hy, sg * 0.905), Vector3(0.05, 0.08, 0.05), 0.012, DARK, "painted")
	for e: float in [-1.0, 1.0]:
		var px := e * (2.215 if e > 0 else 2.226)
		_rbox(Vector3(px, 0.43, 0), Vector3(0.008, 0.11, 0.5), 0.003, Color(0.93, 0.93, 0.88) if e < 0 else Color(0.92, 0.8, 0.25), "car_paint")
		_words("H1D 3 ME", Vector3(px + e * 0.006, 0.43, 0), 90.0 * e, 0.085, DARK)
	_words("DELIVERIES", Vector3(2.172, 1.0, -0.45), 90.0, 0.11, teal)
	_words("NOTHING IN HERE", Vector3(2.172, 1.0, 0.47), 90.0, 0.085, teal)
	# roof: pressed ribs
	for i in 4:
		_rbox(Vector3(0.75, 2.252, -0.54 + float(i) * 0.36), Vector3(2.2, 0.02, 0.07), 0.009, paint, "car_paint")


## A big waste skip on castors with two plastic lids. Back towards -Z.
func _skip(size: Vector3, paint: Color) -> void:
	var w := size.x * 0.5
	var d := size.z * 0.5
	var low := 0.2
	var rim := size.y - 0.2
	var rings: Array = []
	for s: Array in [[low, 0.9, 0.8], [low + 0.02, 0.91, 0.82], [rim - 0.1, 0.965, 0.95], [rim, 0.965, 0.95]]:
		rings.append(_ring_y(float(s[0]), w * float(s[1]), d * float(s[2]), 0.035))
	_loft(rings, paint, "painted_metal")
	_rbox(Vector3(0, rim, 0), Vector3(w * 2.0, 0.09, d * 2.0), 0.025, paint.darkened(0.15), "painted_metal")
	for i in 5: # pressed ribs, front and back
		var x := w * (-0.8 + 0.4 * float(i))
		for sg: float in [-1.0, 1.0]:
			_tube(Vector3(x, low + 0.06, sg * d * 0.83), Vector3(x, rim - 0.06, sg * d * 0.955), 0.028, 0.028, paint, "painted_metal", 8)
	for sg: float in [-1.0, 1.0]: # pockets for the lorry's forks, and the trunnions
		_rbox(Vector3(sg * w * 0.96, rim - 0.2, 0), Vector3(0.1, 0.16, d * 1.2), 0.02, paint.darkened(0.25), "painted_metal")
		_cyl(Vector3(sg * w * 0.94, rim - 0.2, 0), Vector3(sg * (w + 0.0), rim - 0.2, 0), 0.05, 0.05, STEEL, "metal", 14)
	# lids: lower at the front, so rain runs off
	var keep := _t
	var slope := atan2(0.11, d * 2.0)
	for sg: float in [-1.0, 1.0]:
		_t = keep * Transform3D(Basis(Vector3.RIGHT, slope), Vector3(sg * w * 0.5, rim + 0.115, 0))
		_rbox(Vector3.ZERO, Vector3(w * 0.97, 0.05, d * 2.02), 0.02, DARK.lightened(0.06), "painted")
		for i in 3:
			_rbox(Vector3((float(i) - 1.0) * w * 0.28, 0.028, 0), Vector3(0.06, 0.025, d * 1.8), 0.01, DARK.lightened(0.06), "painted")
		_rbox(Vector3(0, 0.0, d * 0.99), Vector3(0.3, 0.03, 0.09), 0.012, DARK, "painted")
	_t = keep
	_tube(Vector3(-w * 0.97, rim + 0.16, -d * 0.97), Vector3(w * 0.97, rim + 0.16, -d * 0.97), 0.018, 0.018, STEEL, "metal", 10)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var c := Vector3(sx * w * 0.76, 0.1, sz * d * 0.62)
			_rbox(c + Vector3(0, 0.09, 0), Vector3(0.13, 0.05, 0.13), 0.01, STEEL.darkened(0.3), "metal")
			_cyl(c + Vector3(-0.03, 0, 0), c + Vector3(0.03, 0, 0), 0.1, 0.1, RUBBER, "painted", 18)
			_cyl(c + Vector3(-0.034, 0, 0), c + Vector3(0.034, 0, 0), 0.045, 0.045, STEEL, "metal", 12)
	var face := atan2(d * 0.13, rim - 0.1 - low)
	_t = keep * Transform3D(Basis(Vector3.RIGHT, face), Vector3(0, (low + rim) * 0.5 + 0.04, d * 0.905 + 0.034))
	_rbox(Vector3.ZERO, Vector3(0.92, 0.28, 0.012), 0.005, Color(0.93, 0.92, 0.86), "painted_metal")
	_words("WASTE ONLY", Vector3(0, 0.03, 0.012), 0.0, 0.15, Color(0.1, 0.22, 0.14))
	_words("no hiding, please", Vector3(0, -0.085, 0.012), 0.0, 0.055, Color(0.1, 0.22, 0.14))
	_t = keep


## A garden screen: overlapping upright boards between posts with caps, a rail top and bottom. No gaps to see through.
func _screen(size: Vector3, color: Color) -> void:
	var along_x := size.x >= size.z
	var long := maxf(size.x, size.z)
	var keep := _t
	if not along_x:
		_t = keep * Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3.ZERO)
	var n := maxi(int(round(long / 0.145)), 2)
	var step := long / float(n)
	var top := size.y - 0.055
	for i in n:
		var x := -long * 0.5 + (float(i) + 0.5) * step
		var tint := color.lightened(0.1 * _chance(i * 7 + 1)).darkened(0.14 * _chance(i * 13 + 5))
		_rbox(Vector3(x, 0.05 + (top - 0.05) * 0.5, 0.014 if i % 2 == 0 else -0.014), Vector3(step + 0.034, top - 0.05, 0.022), 0.005, tint, "wood_up")
	for y: float in [0.24, top - 0.16]:
		for sg: float in [-1.0, 1.0]:
			_rbox(Vector3(0, y, sg * 0.042), Vector3(long, 0.075, 0.032), 0.006, color.darkened(0.08), "wood")
	_rbox(Vector3(0, top + 0.02, 0), Vector3(long, 0.035, 0.135), 0.01, color.darkened(0.05), "wood")
	var posts := maxi(int(round(long / 2.0)), 1)
	for i in posts + 1:
		var x := -long * 0.5 + float(i) / float(posts) * long
		x = clampf(x, -long * 0.5 + 0.05, long * 0.5 - 0.05)
		_rbox(Vector3(x, (size.y + 0.03) * 0.5, 0), Vector3(0.105, size.y + 0.03, 0.15), 0.01, color.darkened(0.2), "wood_up")
		_pyramid(Vector3(x, size.y + 0.03, 0), Vector2(0.15, 0.19), 0.05, color.darkened(0.28), "wood")
	_t = keep


## Shed walls: boards lying over each other, with corner posts.
func _boards(size: Vector3, color: Color) -> void:
	var along_x := size.x >= size.z
	var long := maxf(size.x, size.z)
	var thick := minf(size.x, size.z)
	var keep := _t
	if not along_x:
		_t = keep * Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3.ZERO)
	var n := maxi(int(round(size.y / 0.16)), 1)
	var step := size.y / float(n)
	_box(Vector3(0, size.y * 0.5, 0), Vector3(long, size.y, thick * 0.72), color.darkened(0.3), "wood")
	for i in n:
		var tint := color.lightened(0.08 * _chance(i * 11 + 3)).darkened(0.12 * _chance(i * 5 + 2))
		var y := float(i) * step
		for sg: float in [-1.0, 1.0]: # thicker at the bottom edge: each board laps the one below
			var zb := sg * (thick * 0.5 + 0.004)
			var zt := sg * (thick * 0.5 - 0.016)
			var zi := sg * thick * 0.34
			var e := long * 0.5
			_quad([Vector3(-e, y, zb), Vector3(e, y, zb), Vector3(e, y + step, zt), Vector3(-e, y + step, zt)], Vector3(0, 0.12, sg).normalized(), tint, "wood")
			_quad([Vector3(-e, y, zi), Vector3(e, y, zi), Vector3(e, y, zb), Vector3(-e, y, zb)], Vector3.DOWN, tint.darkened(0.3), "wood")
	for sg: float in [-1.0, 1.0]:
		_rbox(Vector3(sg * (long * 0.5 - 0.035), size.y * 0.5, 0), Vector3(0.1, size.y, thick + 0.05), 0.008, color.darkened(0.22), "wood_up")
	_t = keep


## A cast lamp post with a lantern on top. `h` is the height of the post; the light hangs 10-15 cm above it.
func _lamp(h: float, color: Color, tall := false) -> void:
	var r := 1.15 if tall else 1.0
	_lathe(Vector3.ZERO, [[0.0, 0.125], [0.05, 0.125], [0.07, 0.11], [0.1, 0.095], [0.13, 0.075], [0.3, 0.066], [0.33, 0.076], [0.36, 0.076], [0.39, 0.05],
		[0.46, 0.036], [h * 0.62, 0.031], [h * 0.62 + 0.02, 0.043], [h * 0.62 + 0.05, 0.043], [h * 0.62 + 0.07, 0.029], [h - 0.16, 0.026],
		[h - 0.13, 0.042], [h - 0.1, 0.042], [h - 0.07, 0.026], [h - 0.02, 0.05], [h, 0.06]], r, color, "dark_steel")
	for i in 8: # fluting round the foot
		var a := TAU * float(i) / 8.0
		_tube(Vector3(cos(a), 0, sin(a)) * 0.072 * r + Vector3(0, 0.14, 0), Vector3(cos(a), 0, sin(a)) * 0.064 * r + Vector3(0, 0.3, 0), 0.009, 0.009, color, "dark_steel", 6)
	_t = _t * Transform3D(Basis.IDENTITY, Vector3(0, h, 0))
	_lantern(color)


## A four-sided lantern standing on its own foot (the origin).
func _lantern(color: Color) -> void:
	_rbox(Vector3(0, 0.012, 0), Vector3(0.19, 0.024, 0.19), 0.008, color, "dark_steel")
	_frustum(0.024, 0.075, 0.27, 0.108, Color(1.0, 0.93, 0.74), "lit" if night else "lantern")
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			_tube(Vector3(sx * 0.078, 0.02, sz * 0.078), Vector3(sx * 0.111, 0.275, sz * 0.111), 0.0085, 0.0085, color, "dark_steel", 6)
	_rbox(Vector3(0, 0.28, 0), Vector3(0.27, 0.022, 0.27), 0.008, color, "dark_steel")
	_frustum(0.29, 0.125, 0.36, 0.05, color, "dark_steel")
	_lathe(Vector3(0, 0.355, 0), [[0.0, 0.05], [0.02, 0.05], [0.03, 0.03], [0.045, 0.018], [0.055, 0.028], [0.072, 0.03], [0.088, 0.02], [0.1, 0.004]], 1.0, color, "dark_steel")


## A letter box with a round top on a wooden post, its door towards +Z.
func _mailbox(paint: Color) -> void:
	_rbox(Vector3(0, 0.58, 0), Vector3(0.1, 1.16, 0.1), 0.01, Color(0.4, 0.29, 0.19), "wood_up")
	_tube(Vector3(0, 0.82, 0.02), Vector3(0, 1.12, 0.2), 0.028, 0.028, Color(0.4, 0.29, 0.19), "wood", 4)
	_rbox(Vector3(0, 1.175, 0), Vector3(0.2, 0.035, 0.46), 0.008, Color(0.36, 0.26, 0.17), "wood")
	var rings: Array = []
	for s: Array in [[-0.29, 0.94], [-0.275, 1.0], [0.255, 1.0], [0.256, 1.07], [0.285, 1.07], [0.3, 1.0]]:
		var ring := PackedVector3Array()
		var k := float(s[1])
		ring.append(Vector3(-0.105 * k, -0.11 * k, float(s[0])))
		for i in 13:
			var a := PI - PI * float(i) / 12.0
			ring.append(Vector3(cos(a) * 0.105 * k, 0.02 + sin(a) * 0.105 * k, float(s[0])))
		ring.append(Vector3(0.105 * k, -0.11 * k, float(s[0])))
		for i in ring.size():
			ring[i] += Vector3(0, 1.305, 0)
		rings.append(ring)
	_loft(rings, paint, "car_paint")
	_rbox(Vector3(0, 1.4, 0.31), Vector3(0.035, 0.05, 0.025), 0.008, STEEL, "metal")
	_cyl(Vector3(0.105, 1.31, 0.05), Vector3(0.125, 1.31, 0.05), 0.018, 0.018, STEEL, "metal", 12)
	_rbox(Vector3(0.122, 1.43, 0.05), Vector3(0.008, 0.25, 0.022), 0.003, Color(0.75, 0.1, 0.08), "car_paint")
	_rbox(Vector3(0.122, 1.53, 0.005), Vector3(0.008, 0.07, 0.1), 0.003, Color(0.75, 0.1, 0.08), "car_paint")
	for sg: float in [-1.0, 1.0]:
		_words("24", Vector3(sg * 0.1065, 1.29, -0.12), 90.0 * sg, 0.1, Color(0.96, 0.95, 0.9))


## One wall of a toilet stall: a laminate sheet with a dark core on steel feet, a post at its free ends and a rail on top.
## The sheet is as thick as the box it stands for, so what hangs on that box still touches it.
func _stall(size: Vector3, color: Color) -> void:
	var along_x := size.x >= size.z
	var long := maxf(size.x, size.z)
	var thick := minf(size.x, size.z)
	var keep := _t
	if not along_x:
		_t = keep * Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3.ZERO)
	var gap := 0.11
	var top := size.y - 0.035
	_rbox(Vector3(0, (gap + top) * 0.5, 0), Vector3(long, top - gap, thick), 0.006, color, "worktop")
	_rbox(Vector3(0, (gap + top) * 0.5, 0), Vector3(long + 0.006, top - gap + 0.006, thick * 0.55), 0.002, Color(0.12, 0.11, 0.1), "painted")
	_rbox(Vector3(0, size.y - 0.015, 0), Vector3(long + 0.01, 0.035, minf(thick, 0.06) + 0.014), 0.007, Color(0.7, 0.72, 0.73), "painted_metal")
	var feet := 2 if long < 1.2 else 3
	for i in feet:
		var x := lerpf(-long * 0.5 + 0.12, long * 0.5 - 0.12, float(i) / float(feet - 1))
		_lathe(Vector3(x, 0, 0), [[0.0, 0.034], [0.008, 0.034], [0.014, 0.018], [gap, 0.018]], 1.0, STEEL, "metal")
		_rbox(Vector3(x, gap + 0.03, 0), Vector3(0.06, 0.06, thick + 0.012), 0.005, STEEL, "metal")
	for sg: float in [-1.0, 1.0]: # steel edging at both ends
		_rbox(Vector3(sg * (long * 0.5 - 0.004), size.y * 0.5, 0), Vector3(0.018, size.y - 0.01, thick + 0.01), 0.004, Color(0.7, 0.72, 0.73), "painted_metal")
	_t = keep


## An air-conditioning unit on a wall: casing, round fan grille and side louvres. Its front towards +Z.
func _fan(size: Vector3, color: Color) -> void:
	var w := size.x
	var h := size.y
	var d := size.z
	_rbox(Vector3(0, h * 0.5, 0), size, 0.035, color, "painted_metal")
	var c := Vector3(-w * 0.14, h * 0.5, d * 0.5)
	var r := minf(h, w) * 0.41
	_cyl(c + Vector3(0, 0, -0.004), c + Vector3(0, 0, 0.004), r, r, DARK, "painted", 32)
	for i in 5: # blades behind the guard
		var a := TAU * float(i) / 5.0
		var u := Vector3(cos(a), sin(a), 0)
		var v := Vector3(-sin(a), cos(a), 0)
		_quad([c + u * 0.07 + Vector3(0, 0, 0.006), c + u * r * 0.86 - v * 0.05 + Vector3(0, 0, 0.006), c + u * r * 0.86 + v * 0.11 + Vector3(0, 0, 0.012), c + u * 0.07 + v * 0.06 + Vector3(0, 0, 0.012)],
			Vector3.BACK, Color(0.27, 0.28, 0.3), "painted")
	for k: float in [1.0, 0.8, 0.6, 0.4, 0.22]:
		_hoop(c + Vector3(0, 0, 0.02), r * k, 0.008 if k < 1.0 else 0.016, color.darkened(0.25), "metal")
	for i in 8:
		var a := TAU * float(i) / 8.0 + 0.2
		var u := Vector3(cos(a), sin(a), 0)
		_tube(c + u * r * 0.2 + Vector3(0, 0, 0.02), c + u * r + Vector3(0, 0, 0.02), 0.005, 0.005, color.darkened(0.25), "metal", 5)
	_cyl(c + Vector3(0, 0, 0.012), c + Vector3(0, 0, 0.034), r * 0.2, r * 0.17, color.darkened(0.15), "painted_metal", 18)
	for i in 7:
		_rbox(Vector3(w * 0.385, h * 0.24 + float(i) * h * 0.085, d * 0.5 + 0.004), Vector3(w * 0.15, 0.022, 0.014), 0.004, color.darkened(0.35), "painted_metal")
	for sg: float in [-1.0, 1.0]: # brackets and the pipe to the wall
		_rbox(Vector3(sg * w * 0.34, -0.03, 0), Vector3(0.05, 0.05, d + 0.04), 0.006, DARK, "dark_steel")
		_tube(Vector3(sg * w * 0.34, -0.04, d * 0.3), Vector3(sg * w * 0.34, -0.26, -d * 0.5), 0.014, 0.014, DARK, "dark_steel", 6)
	_tube(Vector3(w * 0.42, 0.04, -d * 0.2), Vector3(w * 0.42, -0.4, -d * 0.42), 0.022, 0.022, Color(0.85, 0.85, 0.82), "painted", 8)


## A grey electrical cabinet on a plinth: door, lock, louvres, a warning sign and the cables going up. Front towards +Z.
func _switch(size: Vector3, color: Color) -> void:
	var w := size.x
	var h := size.y
	var d := size.z
	var f := d * 0.5
	_rbox(Vector3(0, 0.05, 0), Vector3(w + 0.03, 0.1, d + 0.03), 0.012, Color(0.45, 0.45, 0.43), "concrete")
	_rbox(Vector3(0, 0.1 + (h - 0.14) * 0.5, 0), Vector3(w, h - 0.14, d), 0.015, color, "painted_metal")
	_rbox(Vector3(0, h - 0.02, 0.012), Vector3(w + 0.05, 0.04, d + 0.06), 0.012, color.darkened(0.12), "painted_metal")
	_rbox(Vector3(0, h * 0.5 + 0.03, f + 0.004), Vector3(w - 0.06, h - 0.28, 0.016), 0.006, color.lightened(0.06), "painted_metal")
	for hy: float in [0.3, 0.5, 0.7]:
		_cyl(Vector3(-w * 0.5 + 0.032, h * hy - 0.03 + 0.1, f + 0.012), Vector3(-w * 0.5 + 0.032, h * hy + 0.03 + 0.1, f + 0.012), 0.009, 0.009, STEEL, "metal", 8)
	_rbox(Vector3(w * 0.5 - 0.075, h * 0.52, f + 0.018), Vector3(0.03, 0.13, 0.022), 0.008, DARK, "painted")
	_cyl(Vector3(w * 0.5 - 0.075, h * 0.52 - 0.1, f + 0.01), Vector3(w * 0.5 - 0.075, h * 0.52 - 0.1, f + 0.018), 0.012, 0.012, STEEL, "metal", 10)
	for i in 5:
		_rbox(Vector3(0, 0.26 + float(i) * 0.036, f + 0.014), Vector3(w * 0.52, 0.014, 0.014), 0.004, color.darkened(0.3), "painted_metal")
	_warning(Vector3(0, h * 0.74, f + 0.013), 0.2)
	_words("DANGER", Vector3(0, h * 0.74 - 0.075, f + 0.016), 0.0, 0.055, DARK)
	for px: float in [-0.22, 0.0, 0.22]:
		_tube(Vector3(px * w, h - 0.02, -d * 0.25), Vector3(px * w, h + 0.9, -d * 0.25), 0.02, 0.02, STEEL.darkened(0.2), "metal", 8)
		_cyl(Vector3(px * w, h, -d * 0.25), Vector3(px * w, h + 0.03, -d * 0.25), 0.032, 0.032, DARK, "painted", 10)
	_rbox(Vector3(0, h + 0.6, -d * 0.25), Vector3(w * 0.62, 0.03, 0.06), 0.006, STEEL, "metal")


## A small wall box where cables meet: lid, four screws and cable glands. Front towards +Z.
func _junction(size: Vector3, color: Color) -> void:
	var c := Vector3(0, size.y * 0.5, 0)
	var f := size.z * 0.5
	_rbox(c, size, 0.015, color, "painted_metal")
	_rbox(c + Vector3(0, 0, f), Vector3(size.x - 0.02, size.y - 0.02, 0.018), 0.007, color.lightened(0.08), "painted_metal")
	for sx: float in [-1.0, 1.0]:
		for sy: float in [-1.0, 1.0]:
			var p := c + Vector3(sx * (size.x * 0.5 - 0.03), sy * (size.y * 0.5 - 0.03), f + 0.008)
			_cyl(p, p + Vector3(0, 0, 0.005), 0.009, 0.009, STEEL, "metal", 8)
		_cyl(c + Vector3(sx * size.x * 0.5, 0, 0), c + Vector3(sx * (size.x * 0.5 + 0.035), 0, 0), 0.034, 0.028, DARK, "painted", 10)
	_tube(c + Vector3(0, -size.y * 0.5, 0), c + Vector3(0, -size.y * 0.5 - 0.5, -f * 0.5), 0.016, 0.016, STEEL.darkened(0.25), "metal", 8)
	_warning(c + Vector3(0, 0, f + 0.0095), minf(size.x, size.y) * 0.5)


## A yellow triangle with a lightning bolt.
func _warning(at: Vector3, s: float) -> void:
	var z := Vector3(0, 0, 0.002)
	for k: Array in [[1.0, DARK, 0.0], [0.84, Color(0.95, 0.76, 0.1), 1.0]]:
		var r := s * 0.58 * float(k[0])
		var p: Array = []
		for i in 3:
			var a := PI * 0.5 + TAU * float(i) / 3.0
			p.append(at + Vector3(cos(a) * r, sin(a) * r + s * 0.08, 0) + z * float(k[2]))
		_tri(p[0], p[1], p[2], Vector3.BACK, Vector3.BACK, Vector3.BACK, k[1], "painted")
	var o := at + z * 2.0 + Vector3(0, s * 0.08, 0)
	_tri(o + Vector3(0.04, 0.26, 0) * s, o + Vector3(-0.12, -0.02, 0) * s, o + Vector3(0.03, -0.02, 0) * s, Vector3.BACK, Vector3.BACK, Vector3.BACK, DARK, "painted")
	_tri(o + Vector3(-0.04, -0.24, 0) * s, o + Vector3(0.12, 0.04, 0) * s, o + Vector3(-0.03, 0.04, 0) * s, Vector3.BACK, Vector3.BACK, Vector3.BACK, DARK, "painted")


## A wheel: tyre, rim, five holes and a cap. `sg` = the side it looks out of (along Z).
func _wheel(c: Vector3, r: float, width: float, sg: float) -> void:
	var keep := _t
	_t = keep * Transform3D(Basis(Vector3.RIGHT, PI * 0.5 * sg), c)
	var h := width * 0.5
	_lathe(Vector3(0, -h, 0), [[0.0, 0.0], [0.0, r * 0.86], [0.02, r * 0.97], [0.05, r], [width - 0.05, r], [width - 0.02, r * 0.97], [width, r * 0.88], [width - 0.004, r * 0.66]], 1.0, RUBBER, "painted")
	_lathe(Vector3(0, h, 0), [[-0.01, r * 0.67], [0.004, r * 0.66], [0.002, r * 0.6], [-0.025, r * 0.54], [-0.03, r * 0.3], [0.008, r * 0.22], [0.016, r * 0.18], [0.018, 0.0]], 1.0, STEEL, "metal")
	for i in 8:
		var a := TAU * float(i) / 8.0
		var p := Vector3(cos(a) * r * 0.43, h - 0.027, sin(a) * r * 0.43)
		_cyl(p, p + Vector3(0, 0.003, 0), r * 0.07, r * 0.07, DARK, "painted", 10)
	_t = keep


## The dark opening over a wheel, with a lip.
func _arch(c: Vector3, r: float, sg: float, lip: float) -> void:
	var last := Vector3.ZERO
	for i in 21:
		var a := -0.12 + (PI + 0.24) * float(i) / 20.0
		var p := c + Vector3(cos(a) * r, sin(a) * r, sg * 0.016)
		if i > 0:
			_tri(c + Vector3(0, 0, sg * 0.016), last, p, Vector3(0, 0, sg), Vector3(0, 0, sg), Vector3(0, 0, sg), Color(0.03, 0.03, 0.033), "painted")
			_tube(last, p, lip, lip, DARK, "painted", 6)
		last = p


# ------------------------------------------------------------------ shapes

## A triangle that faces the way its normals point, whatever order its corners come in.
func _tri(a: Vector3, b: Vector3, c: Vector3, na: Vector3, nb: Vector3, nc: Vector3, color: Color, kind: String) -> void:
	var st: SurfaceTool = _tools.get(kind)
	if st == null:
		st = SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		_tools[kind] = st
	var g := (b - a).cross(c - a)
	if g.length_squared() < 1e-14:
		return
	var order := [[a, na], [c, nc], [b, nb]] if g.dot(na + nb + nc) > 0.0 else [[a, na], [b, nb], [c, nc]]
	for v: Array in order:
		st.set_color(color)
		st.set_normal((_t.basis * (v[1] as Vector3)).normalized())
		st.add_vertex(_t * (v[0] as Vector3))


func _quad(p: Array, n: Vector3, color: Color, kind: String) -> void:
	_tri(p[0], p[1], p[2], n, n, n, color, kind)
	_tri(p[0], p[2], p[3], n, n, n, color, kind)


## A flat sheet with corners `p`, standing `out` proud of them along `n`, with its edges closed.
func _slab(p: Array, n: Vector3, out: float, color: Color, kind: String) -> void:
	var q: Array = []
	for v: Vector3 in p:
		q.append(v + n * out)
	_quad(q, n, color, kind)
	var mid: Vector3 = (p[0] + p[1] + p[2] + p[3]) / 4.0
	for i in 4:
		var a: Vector3 = p[i]
		var b: Vector3 = p[(i + 1) % 4]
		var side := (a + b) * 0.5 - mid
		side = (side - n * side.dot(n)).normalized()
		_quad([a, b, b + n * out, a + n * out], side, color, kind)


func _box(c: Vector3, size: Vector3, color: Color, kind: String) -> void:
	_rbox(c, size, 0.0, color, kind)


## A box with rounded edges.
func _rbox(c: Vector3, size: Vector3, r: float, color: Color, kind: String) -> void:
	var h := size * 0.5
	r = clampf(r, 0.0, minf(h.x, minf(h.y, h.z)) * 0.98)
	for ax in 3:
		var u := (ax + 1) % 3
		var v := (ax + 2) % 3
		for s: float in [-1.0, 1.0]:
			var n := Vector3.ZERO
			n[ax] = s
			var p: Array = []
			for k: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				var q := Vector3.ZERO
				q[ax] = s * h[ax]
				q[u] = k.x * (h[u] - r)
				q[v] = k.y * (h[v] - r)
				p.append(c + q)
			_quad(p, n, color, kind)
			if r <= 0.0:
				continue
			for s2: float in [-1.0, 1.0]: # the edge between this face and the next axis' face
				var m := Vector3.ZERO
				m[u] = s2
				var a0 := Vector3.ZERO
				a0[ax] = s * h[ax]
				a0[u] = s2 * (h[u] - r)
				var b0 := Vector3.ZERO
				b0[ax] = s * (h[ax] - r)
				b0[u] = s2 * h[u]
				var along := Vector3.ZERO
				along[v] = h[v] - r
				_tri(c + a0 - along, c + a0 + along, c + b0 + along, n, n, m, color, kind)
				_tri(c + a0 - along, c + b0 + along, c + b0 - along, n, m, m, color, kind)
	if r <= 0.0:
		return
	for sx: float in [-1.0, 1.0]:
		for sy: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				_tri(c + Vector3(sx * h.x, sy * (h.y - r), sz * (h.z - r)), c + Vector3(sx * (h.x - r), sy * h.y, sz * (h.z - r)), c + Vector3(sx * (h.x - r), sy * (h.y - r), sz * h.z),
					Vector3(sx, 0, 0), Vector3(0, sy, 0), Vector3(0, 0, sz), color, kind)


## A round bar from a to b (open ends).
func _tube(a: Vector3, b: Vector3, ra: float, rb: float, color: Color, kind: String, sides := 10) -> void:
	var d := (b - a).normalized()
	var u := d.cross(Vector3.UP if absf(d.y) < 0.9 else Vector3.RIGHT).normalized()
	var v := d.cross(u)
	for i in sides:
		var n0 := u * cos(TAU * float(i) / sides) + v * sin(TAU * float(i) / sides)
		var n1 := u * cos(TAU * float(i + 1) / sides) + v * sin(TAU * float(i + 1) / sides)
		_tri(a + n0 * ra, a + n1 * ra, b + n1 * rb, n0, n1, n1, color, kind)
		_tri(a + n0 * ra, b + n1 * rb, b + n0 * rb, n0, n1, n0, color, kind)


## The same with its ends closed.
func _cyl(a: Vector3, b: Vector3, ra: float, rb: float, color: Color, kind: String, sides := 16) -> void:
	_tube(a, b, ra, rb, color, kind, sides)
	var d := (b - a).normalized()
	var u := d.cross(Vector3.UP if absf(d.y) < 0.9 else Vector3.RIGHT).normalized()
	var v := d.cross(u)
	for i in sides:
		var n0 := u * cos(TAU * float(i) / sides) + v * sin(TAU * float(i) / sides)
		var n1 := u * cos(TAU * float(i + 1) / sides) + v * sin(TAU * float(i + 1) / sides)
		_tri(a, a + n0 * ra, a + n1 * ra, -d, -d, -d, color, kind)
		_tri(b, b + n0 * rb, b + n1 * rb, d, d, d, color, kind)


## A ring of wire in the XY plane.
func _hoop(c: Vector3, r: float, thick: float, color: Color, kind: String) -> void:
	var n := 28
	for i in n:
		var a := TAU * float(i) / n
		var b := TAU * float(i + 1) / n
		_tube(c + Vector3(cos(a), sin(a), 0) * r, c + Vector3(cos(b), sin(b), 0) * r, thick, thick, color, kind, 5)


## Something turned on a lathe round the Y axis: profile [[height, radius], ...] from the bottom up.
func _lathe(c: Vector3, profile: Array, wide: float, color: Color, kind: String, sides := 20) -> void:
	for k in profile.size() - 1:
		var h0 := float(profile[k][0])
		var r0 := float(profile[k][1]) * wide
		var h1 := float(profile[k + 1][0])
		var r1 := float(profile[k + 1][1]) * wide
		var slope := Vector2(h1 - h0, r0 - r1) # (outwards, up) of this strip
		if slope.length() < 1e-6:
			continue
		slope = slope.normalized()
		for i in sides:
			var d0 := Vector3(cos(TAU * float(i) / sides), 0, sin(TAU * float(i) / sides))
			var d1 := Vector3(cos(TAU * float(i + 1) / sides), 0, sin(TAU * float(i + 1) / sides))
			var n0 := d0 * slope.x + Vector3.UP * slope.y
			var n1 := d1 * slope.x + Vector3.UP * slope.y
			var up0 := Vector3(0, h0, 0)
			var up1 := Vector3(0, h1, 0)
			_tri(c + d0 * r0 + up0, c + d1 * r0 + up0, c + d1 * r1 + up1, n0, n1, n1, color, kind)
			_tri(c + d0 * r0 + up0, c + d1 * r1 + up1, c + d0 * r1 + up1, n0, n1, n0, color, kind)


## Four sloping sides: half width `w0` at height `y0` to `w1` at `y1`, closed on top and bottom.
func _frustum(y0: float, w0: float, y1: float, w1: float, color: Color, kind: String) -> void:
	for i in 4:
		var b := Basis(Vector3.UP, PI * 0.5 * float(i))
		_quad([b * Vector3(-w0, y0, w0), b * Vector3(w0, y0, w0), b * Vector3(w1, y1, w1), b * Vector3(-w1, y1, w1)], b * Vector3(0, w0 - w1, y1 - y0).normalized(), color, kind)
	_quad([Vector3(-w1, y1, -w1), Vector3(w1, y1, -w1), Vector3(w1, y1, w1), Vector3(-w1, y1, w1)], Vector3.UP, color, kind)
	_quad([Vector3(-w0, y0, -w0), Vector3(w0, y0, -w0), Vector3(w0, y0, w0), Vector3(-w0, y0, w0)], Vector3.DOWN, color, kind)


func _pyramid(c: Vector3, base: Vector2, h: float, color: Color, kind: String) -> void:
	var x := base.x * 0.5
	var z := base.y * 0.5
	var p := [c + Vector3(-x, 0.018, -z), c + Vector3(x, 0.018, -z), c + Vector3(x, 0.018, z), c + Vector3(-x, 0.018, z)]
	_box(c + Vector3(0, 0.009, 0), Vector3(base.x, 0.018, base.y), color, kind)
	for i in 4:
		var a: Vector3 = p[i]
		var b: Vector3 = p[(i + 1) % 4]
		var tip := c + Vector3(0, 0.018 + h, 0)
		var n := (b - a).cross(tip - a).normalized()
		if n.y < 0.0:
			n = -n
		_tri(a, b, tip, n, n, n, color, kind)


## An outline across the X axis: a box with round corners (big ones on top), 24 points.
func _ring_x(x: float, y0: float, y1: float, half: float, top: float, bottom: float) -> PackedVector3Array:
	var out := PackedVector3Array()
	for q in 4:
		var r := bottom if q == 0 or q == 3 else top
		var cz := (half - r) * (1.0 if q < 2 else -1.0)
		var cy := y0 + r if q == 0 or q == 3 else y1 - r
		for i in 6:
			var a := -PI * 0.5 + PI * 0.5 * (float(q) + float(i) / 5.0)
			out.append(Vector3(x, cy + sin(a) * r, cz + cos(a) * r))
	return out


## An outline across the Y axis.
func _ring_y(y: float, hx: float, hz: float, r: float) -> PackedVector3Array:
	var out := PackedVector3Array()
	for q in 4:
		var cx := (hx - r) * (1.0 if q == 0 or q == 3 else -1.0)
		var cz := (hz - r) * (1.0 if q < 2 else -1.0)
		for i in 5:
			var a := PI * 0.5 * (float(q) + float(i) / 4.0)
			out.append(Vector3(cx + cos(a) * r, y, cz + sin(a) * r))
	return out


## A skin over a row of outlines, closed at both ends. Smooth, but big flat sides stay flat: each corner's normal is
## the mean of the sheets around it, the large ones counting most.
func _loft(rings: Array, color: Color, kind: String) -> void:
	var m := (rings[0] as PackedVector3Array).size()
	var heart := Vector3.ZERO
	for r: PackedVector3Array in rings:
		for p in r:
			heart += p / float(m * rings.size())
	var normals: Array = []
	for r in rings:
		var list := PackedVector3Array()
		list.resize(m)
		normals.append(list)
	for k in rings.size() - 1:
		var axis := _middle(rings[k + 1]) - _middle(rings[k])
		for i in m:
			var j := (i + 1) % m
			var a: Vector3 = rings[k][i]
			var b: Vector3 = rings[k][j]
			var c: Vector3 = rings[k + 1][j]
			var d: Vector3 = rings[k + 1][i]
			var n := (c - a).cross(d - b)
			var out := (a + b + c + d) * 0.25 - (_middle(rings[k]) + _middle(rings[k + 1])) * 0.5
			if n.dot(out - axis.normalized() * out.dot(axis.normalized())) < 0.0:
				n = -n
			for at: Array in [[k, i], [k, j], [k + 1, i], [k + 1, j]]:
				normals[at[0]][at[1]] += n
	for k in rings.size() - 1:
		for i in m:
			var j := (i + 1) % m
			_tri(rings[k][i], rings[k][j], rings[k + 1][j], normals[k][i].normalized(), normals[k][j].normalized(), normals[k + 1][j].normalized(), color, kind)
			_tri(rings[k][i], rings[k + 1][j], rings[k + 1][i], normals[k][i].normalized(), normals[k + 1][j].normalized(), normals[k + 1][i].normalized(), color, kind)
	for e: int in [0, rings.size() - 1]:
		var c := _middle(rings[e])
		var n := (c - _middle(rings[1 if e == 0 else e - 1])).normalized()
		for i in m:
			_tri(c, rings[e][i], rings[e][(i + 1) % m], n, n, n, color, kind)


func _middle(r: PackedVector3Array) -> Vector3:
	var s := Vector3.ZERO
	for p in r:
		s += p
	return s / float(r.size())


func _chance(n: int) -> float:
	return MapDetail.hash01(n + count * 97)


## Words painted on something, reading towards +Z turned by `yaw`.
func _words(words: String, at: Vector3, yaw: float, tall: float, color: Color) -> void:
	_texts.append([words, _t * Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)), at), tall, color])


# ------------------------------------------------------------------ the mesh

func _commit() -> void:
	if _tools.is_empty():
		return
	var root := Node3D.new()
	root.name = "Scenery"
	map.add_child(root)
	for kind: String in _tools:
		var mi := MeshInstance3D.new()
		mi.mesh = (_tools[kind] as SurfaceTool).commit()
		mi.material_override = _material(kind)
		root.add_child(mi)
	var font: Font = load("res://assets/fonts/BarlowCondensed-SemiBold.ttf")
	for w: Array in _texts:
		var l := Label3D.new()
		l.text = w[0]
		l.font = font
		l.font_size = 96
		l.pixel_size = float(w[2]) / 68.0 # (a capital letter of this font is 68 of its 96 points tall)
		l.modulate = w[3]
		l.outline_size = 0
		l.shaded = true
		l.double_sided = false
		l.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		l.alpha_cut = Label3D.ALPHA_CUT_DISABLED
		l.transform = w[1]
		root.add_child(l)
	print("[PH] scenery: %d things, %d surfaces" % [count, _tools.size()])


func _material(kind: String) -> Material:
	if not kind.begins_with("lit") and kind != "lantern" and kind != "glass_dark":
		return MapDetail.vertex_material(kind)
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.resource_name = "mat_glass"
	match kind:
		"glass_dark":
			m.roughness = 0.08
			m.metallic = 0.55 # (mostly the sky and the street in it)
			m.metallic_specular = 0.9
		"lantern": # by day: frosted, catching a little light
			m.roughness = 0.35
			m.emission_enabled = true
			m.emission = Color(1.0, 0.86, 0.6)
			m.emission_energy_multiplier = 0.15
		"lit":
			m.emission_enabled = true
			m.emission = Color(1.0, 0.87, 0.62)
			m.emission_energy_multiplier = 2.2
		"lit_red":
			m.emission_enabled = true
			m.emission = Color(0.7, 0.03, 0.02)
			m.emission_energy_multiplier = 0.5
	return m
