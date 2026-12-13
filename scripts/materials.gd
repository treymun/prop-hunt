class_name Materials
extends RefCounted
## Shared material library for the map and props. One StandardMaterial3D per (kind, colour,
## world-space, quality), with one detail + shine texture and one bump texture per kind, shared
## by every colour (baked by tools/bake_surfaces.py into assets/surfaces, 1.22.0). World-space
## triplanar UVs make boxes tile correctly at any size, so maps never need UVs. Low quality skips textures; Medium uses them with softer
## bumps; High uses full-strength bumps and stronger post-processing.
##
## Surface kinds: concrete, plaster, wood_floor, wood, tile, vinyl, carpet, grass,
## asphalt, metal, painted_metal, painted, glass, fabric, dirt, brick, block, boards, metro.
## Tuning lives here because these are look settings, not gameplay balance.

const QUALITY_LOW := 0
const QUALITY_MEDIUM := 1
const QUALITY_HIGH := 2

# roughness, metallic, triplanar scale (1 / metres), normal strength, specular
const KINDS := {
	"concrete": {"rough": 0.93, "metal": 0.0, "scale": 0.32, "bump": 0.8, "spec": 0.25},
	"plaster": {"rough": 0.9, "metal": 0.0, "scale": 0.4, "bump": 0.45, "spec": 0.25},
	# a ceiling is matte whatever it is made of; "as" = what it still sounds like, "tex" = whose textures
	"ceiling": {"rough": 0.97, "metal": 0.0, "scale": 0.5, "bump": 0.3, "spec": 0.08, "as": "painted"},
	"ceiling_metal": {"rough": 0.97, "metal": 0.0, "scale": 0.5, "bump": 0.3, "spec": 0.08, "as": "painted_metal", "tex": "ceiling"},
	"wood_floor": {"rough": 0.6, "metal": 0.0, "scale": 0.5, "bump": 1.0, "spec": 0.38},
	"wood": {"rough": 0.62, "metal": 0.0, "scale": 0.65, "bump": 0.35, "spec": 0.3},
	"wood_up": {"rough": 0.62, "metal": 0.0, "scale": 0.65, "bump": 0.35, "spec": 0.3, "as": "wood"}, # the grain the other way
	"tile": {"rough": 0.42, "metal": 0.0, "scale": 0.3, "bump": 1.0, "spec": 0.45},
	"vinyl": {"rough": 0.78, "metal": 0.0, "scale": 0.4, "bump": 0.7, "spec": 0.2},
	"carpet": {"rough": 1.0, "metal": 0.0, "scale": 1.3, "bump": 0.9, "spec": 0.12},
	"grass": {"rough": 1.0, "metal": 0.0, "scale": 0.25, "bump": 0.9, "spec": 0.18},
	"asphalt": {"rough": 0.91, "metal": 0.0, "scale": 0.24, "bump": 1.0, "spec": 0.3},
	"metal": {"rough": 0.4, "metal": 0.8, "scale": 0.65, "bump": 0.5, "spec": 0.6},
	"painted_metal": {"rough": 0.5, "metal": 0.12, "scale": 0.8, "bump": 0.5, "spec": 0.4},
	"painted": {"rough": 0.72, "metal": 0.0, "scale": 0.9, "bump": 0.5, "spec": 0.3},
	# dark "metal" is steel with paint on it (bare metal hardly shows its own colour: door frames were black glass)
	"dark_steel": {"rough": 0.52, "metal": 0.05, "scale": 0.8, "bump": 0.5, "spec": 0.35, "as": "metal", "tex": "painted_metal"},
	"car_paint": {"rough": 0.24, "metal": 0.0, "scale": 1.0, "bump": 0.0, "spec": 0.5, "as": "painted_metal"},
	"worktop": {"rough": 0.5, "metal": 0.0, "scale": 1.6, "bump": 0.3, "spec": 0.4, "as": "painted", "tex": "plaster"},
	"glass": {"rough": 0.06, "metal": 0.3, "scale": 1.0, "bump": 0.0, "spec": 0.9, "transparent": true},
	"fabric": {"rough": 0.96, "metal": 0.0, "scale": 1.1, "bump": 0.8, "spec": 0.2},
	"brick": {"rough": 0.9, "metal": 0.0, "scale": 0.96, "bump": 1.0, "spec": 0.25},
	"block": {"rough": 0.7, "metal": 0.0, "scale": 0.83, "bump": 1.0, "spec": 0.35},
	"boards": {"rough": 0.6, "metal": 0.0, "scale": 0.71, "bump": 1.0, "spec": 0.4},
	"metro": {"rough": 0.3, "metal": 0.0, "scale": 1.11, "bump": 1.0, "spec": 0.5},
	"dirt": {"rough": 1.0, "metal": 0.0, "scale": 0.38, "bump": 1.0, "spec": 0.15},
}

## How bright each texture is on the whole. Low draws no textures: its flat colours are toned by this, so a place is
## as bright (and a night as dark) as it is for everyone else.
const TONES := {"concrete": 0.83, "plaster": 0.9, "ceiling": 0.95, "wood_floor": 0.85, "wood": 0.87, "wood_up": 0.87, "tile": 0.88,
	"vinyl": 0.88, "carpet": 0.85, "grass": 0.78, "asphalt": 0.76, "metal": 0.9, "painted_metal": 0.95, "painted": 0.95,
	"fabric": 0.86, "brick": 0.85, "block": 0.9, "boards": 0.85, "metro": 0.91, "dirt": 0.8, "checker": 0.89}

static var _materials := {}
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
	_textures.clear()
	_normals.clear()
	_warm_index = 0


static func has_kind(kind: String) -> bool:
	return KINDS.has(kind)


## Dark "metal" is painted steel.
static func finish(kind: String, color: Color) -> String:
	return "dark_steel" if kind == "metal" and color.v < 0.45 else kind


## A colour as Low shows it (see TONES).
static func toned(kind: String, color: Color) -> Color:
	if quality() != QUALITY_LOW or not KINDS.has(kind):
		return color
	var t := float(TONES.get(str((KINDS[kind] as Dictionary).get("tex", kind)), 1.0))
	return Color(color.r * t, color.g * t, color.b * t, color.a)


## What a box of this surface needs where it is: a slab overhead is a matte ceiling, and the grain of
## wood runs along the longest side.
static func for_box(kind: String, center: Vector3, size: Vector3) -> String:
	if size.y <= 0.4 and center.y > 2.2 and minf(size.x, size.z) > 1.5:
		if kind == "painted_metal":
			return "ceiling_metal"
		if kind == "painted" or kind == "plaster":
			return "ceiling"
	if kind == "wood" and (size.y > maxf(size.x, size.z) or (size.y < 0.15 and size.z > size.x * 1.2)):
		return "wood_up"
	return kind


## One shared material for a surface kind and tint. `world` = true uses world-space
## triplanar coordinates (maps); false uses object space (props that move around).
static func surface(kind_name: String, color: Color, world := true, emit_energy := 0.0) -> StandardMaterial3D:
	var kind := finish(kind_name, color) if KINDS.has(kind_name) else "painted"
	var q := quality()
	var key := "%s|%s|%s|%.2f|%d" % [kind, color.to_html(true), str(world), emit_energy, q]
	if _materials.has(key):
		return _materials[key]
	var d: Dictionary = KINDS[kind]
	var m := StandardMaterial3D.new()
	m.resource_name = "mat_%s" % d.get("as", kind) # footsteps and bullet marks ask for it
	m.albedo_color = toned(kind, color)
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
	if q >= QUALITY_MEDIUM and float(d["bump"]) > 0.0: # (glass has no texture)
		m.albedo_texture = _surface_texture(str(d.get("tex", kind)))
		m.roughness = 1.0 # the texture's alpha holds how rough each spot is
		m.roughness_texture = m.albedo_texture
		m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_ALPHA
		m.normal_enabled = true
		m.normal_texture = _normal_texture(str(d.get("tex", kind)))
		m.normal_scale = float(d["bump"]) * (1.0 if q >= QUALITY_HIGH else 0.55)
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
	var two := Image.create(128, 128, false, Image.FORMAT_RGB8) # two cells each way; the joints hide the seam
	two.fill(color_b)
	two.fill_rect(Rect2i(0, 0, 64, 64), color_a)
	two.fill_rect(Rect2i(64, 64, 64, 64), color_a)
	two.generate_mipmaps()
	var m := StandardMaterial3D.new()
	m.resource_name = "mat_checker_%s" % kind
	m.albedo_texture = ImageTexture.create_from_image(two)
	m.albedo_color = Color.WHITE if q >= QUALITY_MEDIUM else Color.WHITE * TONES["checker"]
	m.roughness = float(d["rough"])
	m.metallic_specular = float(d["spec"])
	m.uv1_scale = Vector3(cells.x / 2.0, cells.y / 2.0, 1.0)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	if q >= QUALITY_MEDIUM:
		m.detail_enabled = true # joints and surface detail on top of the two colours
		m.detail_blend_mode = BaseMaterial3D.BLEND_MODE_MUL
		m.detail_albedo = load(FOLDER + "checker_rgb.png")
		m.roughness = 1.0 if kind != "carpet" else 0.95
		m.roughness_texture = _surface_texture("checker")
		m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_ALPHA
		m.normal_enabled = true
		m.normal_texture = _normal_texture("checker")
		m.detail_normal = m.normal_texture # (the detail layer's bumps replace the base ones)
		m.normal_scale = 1.0 if q >= QUALITY_HIGH else 0.55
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


static var _warm_index := 0


## Loads one surface kind's textures per call (the main menu calls it each frame), so the first
## map build does not load them all at once. Returns false when every kind is ready.
static func warm_step() -> bool:
	var keys := KINDS.keys()
	if _warm_index >= keys.size() or quality() < QUALITY_MEDIUM:
		return false
	var kind := str(keys[_warm_index])
	_warm_index += 1
	if float((KINDS[kind] as Dictionary)["bump"]) > 0.0 and not (KINDS[kind] as Dictionary).has("tex"):
		_surface_texture(kind)
		_normal_texture(kind)
	return true


const FOLDER := "res://assets/surfaces/"


static func _surface_texture(kind: String) -> Texture2D:
	if not _textures.has(kind):
		_textures[kind] = load(FOLDER + kind + ".png")
	return _textures[kind]


static func _normal_texture(kind: String) -> Texture2D:
	if not _normals.has(kind):
		_normals[kind] = load(FOLDER + kind + "_n.png")
	return _normals[kind]
