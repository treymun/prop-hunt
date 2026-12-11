class_name Materials
extends RefCounted
## Shared procedural material library for the map and props. One StandardMaterial3D
## per (kind, colour, world-space, quality), with a small generated texture per kind
## (shared by every colour). World-space triplanar UVs make boxes tile correctly at
## any size, so maps never need UVs. Low quality skips textures; Medium uses textures
## plus soft normal maps; High uses full-strength normals and stronger post-processing.
##
## Surface kinds: concrete, plaster, wood_floor, wood, tile, vinyl, carpet, grass,
## asphalt, metal, painted_metal, painted, glass, fabric, dirt.
## Tuning lives here because these are look settings, not gameplay balance.

const TEXTURE_SIZE := 128
## Floors are seen up close at a grazing angle, so their patterns get more pixels.
const HI_RES := {"tile": 256, "wood_floor": 256, "vinyl": 256, "plaster": 256}
const QUALITY_LOW := 0
const QUALITY_MEDIUM := 1
const QUALITY_HIGH := 2

# roughness, metallic, triplanar scale (1 / metres), normal strength, specular
const KINDS := {
	"concrete": {"rough": 0.93, "metal": 0.0, "scale": 0.32, "bump": 0.55, "spec": 0.25},
	"plaster": {"rough": 0.9, "metal": 0.0, "scale": 0.4, "bump": 0.42, "spec": 0.4},
	"wood_floor": {"rough": 0.6, "metal": 0.0, "scale": 0.75, "bump": 0.55, "spec": 0.38},
	"wood": {"rough": 0.62, "metal": 0.0, "scale": 0.65, "bump": 0.5, "spec": 0.45},
	"tile": {"rough": 0.42, "metal": 0.0, "scale": 0.6, "bump": 0.45, "spec": 0.45},
	"vinyl": {"rough": 0.78, "metal": 0.0, "scale": 0.8, "bump": 0.28, "spec": 0.2},
	"carpet": {"rough": 1.0, "metal": 0.0, "scale": 1.3, "bump": 0.45, "spec": 0.12},
	"grass": {"rough": 1.0, "metal": 0.0, "scale": 0.17, "bump": 0.55, "spec": 0.18},
	"asphalt": {"rough": 0.91, "metal": 0.0, "scale": 0.24, "bump": 0.55, "spec": 0.3},
	"metal": {"rough": 0.34, "metal": 0.85, "scale": 0.65, "bump": 0.3, "spec": 0.8},
	"painted_metal": {"rough": 0.48, "metal": 0.22, "scale": 0.8, "bump": 0.25, "spec": 0.55},
	"painted": {"rough": 0.72, "metal": 0.0, "scale": 0.9, "bump": 0.18, "spec": 0.4},
	"glass": {"rough": 0.06, "metal": 0.3, "scale": 1.0, "bump": 0.0, "spec": 0.9, "transparent": true},
	"fabric": {"rough": 0.96, "metal": 0.0, "scale": 1.1, "bump": 0.4, "spec": 0.2},
	"dirt": {"rough": 1.0, "metal": 0.0, "scale": 0.38, "bump": 0.6, "spec": 0.15},
}

static var _materials := {}
static var _images := {}
static var _textures := {}
static var _normals := {}


## Current player-facing graphics quality (0 = Low, 1 = Medium, 2 = High).
static func quality() -> int:
	if DisplayServer.get_name() == "headless": # a dedicated server never renders: skip all texture work
		return QUALITY_LOW
	var loop := Engine.get_main_loop()
	if loop is SceneTree:
		var n := (loop as SceneTree).root.get_node_or_null("Settings")
		if n != null:
			return clampi(int(n.get("graphics_quality")), QUALITY_LOW, QUALITY_HIGH)
	return QUALITY_MEDIUM


## Drop every cached material/texture. Called when the graphics quality changes so the
## next map build picks up the new texture/normal-map level.
static func refresh() -> void:
	_materials.clear()
	_images.clear()
	_textures.clear()
	_normals.clear()
	_warm_index = 0


static func has_kind(kind: String) -> bool:
	return KINDS.has(kind)


## One shared material for a surface kind and tint. `world` = true uses world-space
## triplanar coordinates (maps); false uses object space (props that move around).
static func surface(kind_name: String, color: Color, world := true, emit_energy := 0.0) -> StandardMaterial3D:
	var kind := kind_name if KINDS.has(kind_name) else "painted"
	var q := quality()
	var key := "%s|%s|%s|%.2f|%d" % [kind, color.to_html(true), str(world), emit_energy, q]
	if _materials.has(key):
		return _materials[key]
	var d: Dictionary = KINDS[kind]
	var m := StandardMaterial3D.new()
	m.resource_name = "mat_%s" % kind
	m.albedo_color = color
	m.roughness = float(d["rough"])
	m.metallic = float(d["metal"])
	m.metallic_specular = float(d["spec"])
	m.uv1_triplanar = true
	m.uv1_triplanar_sharpness = 1.0
	m.uv1_world_triplanar = world
	var sc := float(d["scale"])
	m.uv1_scale = Vector3(sc, sc, sc)
	m.uv1_offset = Vector3(0.17, 0.31, 0.07)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	if q >= QUALITY_MEDIUM:
		m.albedo_texture = _surface_texture(kind)
	if q >= QUALITY_HIGH and float(d.get("bump", 0.0)) > 0.0:
		m.normal_enabled = true
		m.normal_texture = _normal_texture(kind)
		m.normal_scale = float(d["bump"])
	elif q >= QUALITY_MEDIUM and float(d.get("bump", 0.0)) > 0.0:
		m.normal_enabled = true
		m.normal_texture = _normal_texture(kind)
		m.normal_scale = float(d["bump"]) * 0.55
	if bool(d.get("transparent", false)):
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_color = Color(color.r, color.g, color.b, color.a * 0.55)
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_ALWAYS
	if emit_energy > 0.0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = emit_energy
	_materials[key] = m
	return m


## Chequered floor as ONE material: a 2x2-cell texture (each cell one tile with grout,
## tinted A/B) repeated across a single plane, instead of one mesh per cell. `cells` is how
## many cells the plane holds along x/z (the plane's UVs run 0..1 over the whole rect).
static func checker(kind_name: String, color_a: Color, color_b: Color, cells: Vector2) -> StandardMaterial3D:
	var kind := kind_name if KINDS.has(kind_name) else "tile"
	var q := quality()
	var key := "checker|%s|%s|%s|%s|%d" % [kind, color_a.to_html(), color_b.to_html(), str(cells), q]
	if _materials.has(key):
		return _materials[key]
	var d: Dictionary = KINDS[kind]
	var s := 128 if q >= QUALITY_MEDIUM else 8
	var height := Image.create(s, s, false, Image.FORMAT_RGB8)
	var albedo := Image.create(s, s, false, Image.FORMAT_RGB8)
	var n := FastNoiseLite.new()
	n.seed = 4242
	var cell := s / 2
	for y in s:
		for x in s:
			var fx := float(x % cell) / float(cell)
			var fy := float(y % cell) / float(cell)
			var edge := minf(minf(fx, 1.0 - fx), minf(fy, 1.0 - fy))
			var h := 1.0
			if q >= QUALITY_MEDIUM:
				h = lerpf(0.45, 0.93 + _fbm(n, float(x) / s, float(y) / s, 12.0, 12.0, 1) * 0.05,
					smoothstep(0.01, 0.05, edge))
			var a := (x / cell + y / cell) % 2 == 0
			var c: Color = (color_a if a else color_b) * h
			height.set_pixel(x, y, Color(h, h, h))
			albedo.set_pixel(x, y, Color(c.r, c.g, c.b))
	albedo.generate_mipmaps()
	var m := StandardMaterial3D.new()
	m.resource_name = "mat_checker_%s" % kind
	m.albedo_texture = ImageTexture.create_from_image(albedo)
	m.roughness = float(d["rough"])
	m.metallic_specular = float(d["spec"])
	m.uv1_scale = Vector3(cells.x / 2.0, cells.y / 2.0, 1.0)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	if q >= QUALITY_MEDIUM:
		m.normal_enabled = true
		var nm := _make_normal(height, 2.2, 128)
		nm.generate_mipmaps(true)
		m.normal_texture = ImageTexture.create_from_image(nm)
		m.normal_scale = float(d.get("bump", 0.4)) * (1.0 if q >= QUALITY_HIGH else 0.55)
	_materials[key] = m
	return m


## Best guess for a furniture/block surface from its tint (maps may override with "mat").
static func guess_block(color: Color) -> String:
	var h := color.h
	var s := color.s
	var v := color.v
	if s >= 0.18 and h >= 0.03 and h <= 0.13:
		return "wood"
	if s < 0.1:
		return "metal" if v < 0.6 else "painted_metal"
	if v >= 0.82:
		return "painted_metal"
	return "painted"


## Best guess for a floor tint (maps may override with a per-tint mat).
static func guess_floor(color: Color) -> String:
	var h := color.h
	var s := color.s
	var v := color.v
	if s >= 0.18 and h >= 0.17 and h <= 0.47:
		return "grass"
	if s >= 0.15 and (h > 0.9 or h < 0.03):
		return "carpet"
	if s >= 0.2 and h > 0.03 and h <= 0.15:
		return "wood_floor"
	return "tile" if v >= 0.55 else "concrete"


static func _surface_image(kind: String) -> Image:
	if _images.has(kind):
		return _images[kind]
	var img := _make_image(kind)
	_images[kind] = img
	return img


static var _warm_index := 0


## Generates one surface kind's textures per call (the main menu calls it each frame), so the
## first map build does not make them all at once: about 1.2 s of a 1.8 s School build
## (polish pass 1.15.0). Returns false when every kind is ready.
static func warm_step() -> bool:
	var keys := KINDS.keys()
	if _warm_index >= keys.size() or quality() < QUALITY_MEDIUM:
		return false
	var kind := str(keys[_warm_index])
	_warm_index += 1
	_surface_texture(kind)
	if float((KINDS[kind] as Dictionary).get("bump", 0.0)) > 0.0:
		_normal_texture(kind)
	return true


static func _surface_texture(kind: String) -> Texture2D:
	if _textures.has(kind):
		return _textures[kind]
	# Mipmaps: without them every fine pattern (fabric weave, tile grout, speckle) aliased into
	# shimmering checks a few metres away, despite the anisotropic filter setting.
	var img := _surface_image(kind).duplicate() as Image
	img.generate_mipmaps()
	var tex := ImageTexture.create_from_image(img)
	_textures[kind] = tex
	return tex


static func _normal_texture(kind: String) -> Texture2D:
	if _normals.has(kind):
		return _normals[kind]
	var nimg := _make_normal(_surface_image(kind), 2.2, 128 if HI_RES.has(kind) else 64)
	nimg.generate_mipmaps(true) # renormalised, so distant bumps fade out instead of sparkling
	var tex := ImageTexture.create_from_image(nimg)
	_normals[kind] = tex
	return tex


## Deterministic integer hash in 0..1, so pixel speckle is stable between runs.
static func _hash2(x: int, y: int) -> float:
	var h := x * 374761393 + y * 668265263
	h = (h ^ (h >> 13)) * 1274126177
	return float(h & 0x7FFFFFFF) / float(0x7FFFFFFF)


## Seamless tiling noise sample: blends the four wrapped corners so the texture tiles.
static func _tile_noise(n: FastNoiseLite, u: float, v: float, px: float, py: float) -> float:
	var x := u * px
	var y := v * py
	var a := n.get_noise_2d(x, y)
	var b := n.get_noise_2d(x - px, y)
	var c := n.get_noise_2d(x, y - py)
	var d := n.get_noise_2d(x - px, y - py)
	return lerpf(lerpf(a, b, u), lerpf(c, d, u), v)


static func _fbm(n: FastNoiseLite, u: float, v: float, px: float, py: float, octaves := 2) -> float:
	var total := 0.0
	var amp := 0.5
	var norm := 0.0
	for i in octaves:
		total += _tile_noise(n, u, v, px, py) * amp
		norm += amp
		px *= 2.0
		py *= 2.0
		amp *= 0.5
	return total / maxf(norm, 0.0001)


## Grayscale detail texture for one surface kind. Tints come from the material colour,
## so every kind stays neutral around 0.8-1.0 (grout/seams are the dark parts).
static func _make_image(kind: String) -> Image:
	var s: int = HI_RES.get(kind, TEXTURE_SIZE)
	var img := Image.create(s, s, false, Image.FORMAT_RGB8)
	var n := FastNoiseLite.new()
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.seed = 1337
	var n2 := FastNoiseLite.new()
	n2.noise_type = FastNoiseLite.TYPE_SIMPLEX
	n2.seed = 7331
	for y in s:
		var v := float(y) / float(s)
		for x in s:
			var u := float(x) / float(s)
			var val := 0.9
			match kind:
				"concrete":
					val = 0.83 + _fbm(n, u, v, 3.0, 3.0, 3) * 0.09 + _fbm(n2, u, v, 22.0, 22.0, 2) * 0.045
					if _hash2(x, y) > 0.986:
						val *= 0.7
					elif _hash2(x, y) < 0.012:
						val *= 1.08
				"plaster":
					# broad roller mottling + fine orange-peel texture, so long walls never read flat
					val = 0.88 + _fbm(n, u, v, 2.0, 2.0, 2) * 0.07 + _fbm(n2, u, v, 14.0, 14.0, 2) * 0.03 						+ _fbm(n2, u, v, 48.0, 48.0, 1) * 0.035 + (_hash2(x, y) - 0.5) * 0.02
				"wood_floor":
					var rows := 7.0
					var ry := v * rows
					var row := int(floor(ry))
					var fy := ry - float(row)
					var edge := minf(fy, 1.0 - fy)
					var seam := smoothstep(0.0, 0.07, edge)
					var joint_a := 0.12 + 0.72 * _hash2(row, 31)
					var joint_b := 0.12 + 0.72 * _hash2(row, 57)
					var dx := absf(u - joint_a)
					dx = minf(dx, 1.0 - dx)
					var dx2 := absf(u - joint_b)
					dx2 = minf(dx2, 1.0 - dx2)
					var butt := smoothstep(0.0, 0.008, dx) # one butt joint per board
					var grain := _fbm(n, u, v, 3.0, 30.0, 2)
					var rings := 0.5 + 0.5 * sin((v * rows * 7.0 + grain * 4.0) * TAU)
					var shade := 0.8 + 0.13 * grain + 0.025 * rings + 0.055 * _hash2(row, 7)
					val = lerpf(0.42, shade, seam * butt)
				"wood":
					var grain := _fbm(n, u, v, 3.0, 20.0, 2)
					var rings := 0.5 + 0.5 * sin((v * 15.0 + grain * 5.0) * TAU)
					val = 0.79 + 0.14 * grain + 0.03 * rings + _fbm(n2, u, v, 18.0, 18.0, 1) * 0.025
				"tile":
					var tiles := 4.0
					var tx := u * tiles
					var ty := v * tiles
					var ix := int(floor(tx))
					var iy := int(floor(ty))
					var fx := tx - float(ix)
					var fy2 := ty - float(iy)
					var edge := minf(minf(fx, 1.0 - fx), minf(fy2, 1.0 - fy2))
					var grout := smoothstep(0.008, 0.045, edge)
					var shade := 0.8 + 0.1 * _hash2(ix, iy) + _fbm(n, u, v, 24.0, 24.0, 1) * 0.035
					val = lerpf(0.4, shade, grout)
				"vinyl":
					# Large-format vinyl tile: soft seams and gentle mottling, matte enough
					# that a shop floor reads as floor instead of a mirror.
					var big := 2.0
					var vx := u * big
					var vy := v * big
					var vix := int(floor(vx))
					var viy := int(floor(vy))
					var vfx := vx - float(vix)
					var vfy := vy - float(viy)
					var vedge := minf(minf(vfx, 1.0 - vfx), minf(vfy, 1.0 - vfy))
					var vseam := smoothstep(0.004, 0.032, vedge)
					var vshade := 0.86 + 0.055 * _hash2(vix, viy) + _fbm(n, u, v, 10.0, 10.0, 2) * 0.035
					val = lerpf(0.62, vshade, vseam)
				"carpet":
					var f := _fbm(n, u, v, 36.0, 36.0, 2)
					var fib := 0.5 + 0.5 * sin((u * 92.0 + v * 37.0) * TAU)
					val = 0.84 + f * 0.065 + fib * 0.028 + _hash2(x, y) * 0.025
				"grass":
					var f := _fbm(n, u, v, 6.0, 6.0, 2)
					var blade := _hash2(x, y)
					# broad light/dark patches (worn and lush areas) so a lawn is not one flat green
					val = 0.83 + f * 0.11 + _fbm(n2, u, v, 1.0, 1.0, 2) * 0.12
					if blade > 0.84:
						val += 0.1
					elif blade < 0.1:
						val -= 0.11
				"asphalt":
					var f := _fbm(n, u, v, 4.0, 4.0, 2)
					var grain := _hash2(x, y)
					val = 0.74 + f * 0.09 + _fbm(n2, u, v, 30.0, 30.0, 1) * 0.04
					if grain > 0.9:
						val += 0.13
					elif grain < 0.06:
						val -= 0.14
				"metal":
					var streak := _fbm(n, u, v, 1.5, 48.0, 2)
					val = 0.84 + streak * 0.09 + _fbm(n2, u, v, 30.0, 3.0, 1) * 0.025
				"painted_metal":
					val = 0.915 + _fbm(n, u, v, 2.0, 2.0, 2) * 0.045 + _fbm(n2, u, v, 18.0, 18.0, 1) * 0.02
				"painted":
					val = 0.925 + _fbm(n, u, v, 2.5, 2.5, 2) * 0.045 + _fbm(n2, u, v, 18.0, 18.0, 1) * 0.015
				"glass":
					val = 0.95 + sin((u * 2.0 + v * 0.35) * TAU) * 0.025 + _fbm(n2, u, v, 2.0, 2.0, 1) * 0.01
				"fabric":
					# fine threads both ways plus fibre noise; a sin*sin product read as a checkerboard
					var threads := (sin(u * TAU * 32.0) + sin(v * TAU * 32.0)) * 0.012
					val = 0.86 + threads + _fbm(n2, u, v, 40.0, 40.0, 1) * 0.05 + _fbm(n, u, v, 6.0, 6.0, 2) * 0.04
				"dirt":
					var f := _fbm(n, u, v, 5.0, 5.0, 3)
					val = 0.78 + f * 0.12 + _fbm(n2, u, v, 26.0, 26.0, 1) * 0.045
					if _hash2(x, y) > 0.97:
						val += 0.1
			img.set_pixel(x, y, Color(val, val, val))
	return img


## Soft normal map from a blurred height image (wide finite differences, so fine pixel
## speckle does not turn into hard contour stripes).
static func _make_normal(img: Image, strength: float, res := 64) -> Image:
	var src := img.duplicate()
	src.resize(res, res, Image.INTERPOLATE_BILINEAR)
	var w: int = src.get_width()
	var h: int = src.get_height()
	var out := Image.create(w, h, false, Image.FORMAT_RGB8)
	for y in h:
		for x in w:
			var l: float = src.get_pixel((x - 2 + w) % w, y).r
			var r: float = src.get_pixel((x + 2) % w, y).r
			var d: float = src.get_pixel(x, (y - 2 + h) % h).r
			var u: float = src.get_pixel(x, (y + 2) % h).r
			var nx := (l - r) * strength
			var ny := (d - u) * strength
			var inv := 1.0 / sqrt(nx * nx + ny * ny + 1.0)
			out.set_pixel(x, y, Color(nx * inv * 0.5 + 0.5, ny * inv * 0.5 + 0.5, inv * 0.5 + 0.5))
	return out
