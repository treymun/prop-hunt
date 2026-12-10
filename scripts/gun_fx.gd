class_name GunFx
## Client-side gun effects (quality pass 6): bullet impacts per surface with fading holes,
## muzzle smoke and ejected casings. Shared meshes and materials are built once.

# group -> [particle colour, particle count, speed, hole?, sparks?]
const IMPACTS := {
	"concrete": [Color(0.72, 0.7, 0.66), 10, 2.2, true, false],
	"tile": [Color(0.92, 0.92, 0.9), 9, 2.6, true, false],
	"wood": [Color(0.55, 0.38, 0.2), 9, 2.8, true, false],
	"metal": [Color(1.0, 0.72, 0.3), 12, 5.0, true, true],
	"grass": [Color(0.38, 0.3, 0.18), 10, 2.0, false, false],
	"carpet": [Color(0.55, 0.52, 0.5), 6, 1.2, false, false],
	"glass": [Color(0.8, 0.9, 1.0), 10, 3.0, true, false],
	"prop": [Color(0.85, 0.82, 0.75), 8, 2.0, false, false],
}

static var _holes: Array[Node] = []
static var _hole_tex: Texture2D = null
static var _bit_mesh: Mesh = null
static var _spark_mesh: Mesh = null
static var _smoke_mesh: Mesh = null
static var _casing_mesh: Mesh = null


static func _headless() -> bool:
	return DisplayServer.get_name() == "headless"


## Debris (or sparks), a bullet hole that fades after a while, and the impact sound.
static func impact(parent: Node, pos: Vector3, normal: Vector3, group: String, sound := true) -> void:
	if sound:
		Sfx.play_at(parent, "impact_" + group, pos, -7.0, 5.0)
	if _headless():
		return
	var spec: Array = IMPACTS.get(group, IMPACTS["concrete"])
	var sparks: bool = spec[4]
	var parts := CPUParticles3D.new()
	parts.one_shot = true
	parts.amount = int(spec[1])
	parts.lifetime = 0.28 if sparks else 0.55
	parts.explosiveness = 1.0
	parts.local_coords = false
	parts.direction = normal
	parts.spread = 38.0 if sparks else 55.0
	parts.initial_velocity_min = float(spec[2]) * 0.5
	parts.initial_velocity_max = float(spec[2])
	parts.gravity = Vector3(0, -9.0 if sparks else -5.0, 0)
	parts.scale_amount_min = 0.5
	parts.scale_amount_max = 1.3
	parts.mesh = _spark() if sparks else _bit()
	parts.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var col: Color = spec[0]
	var ramp := Gradient.new()
	ramp.set_color(0, col)
	ramp.set_color(1, Color(col.r, col.g, col.b, 0.0))
	parts.color_ramp = ramp
	if sparks:
		parts.particle_flag_align_y = true
	parent.add_child(parts)
	parts.global_position = pos + normal * 0.03
	parts.emitting = true
	parts.finished.connect(parts.queue_free)
	if group != "grass" and group != "carpet" and group != "prop": # a little dust cloud too
		smoke(parent, pos + normal * 0.06, 2, Color(col.r, col.g, col.b, 0.35))
	if bool(spec[3]):
		_hole(parent, pos, normal, group)


static func _hole(parent: Node, pos: Vector3, normal: Vector3, group: String) -> void:
	var d := Decal.new()
	d.texture_albedo = _hole_texture()
	d.size = Vector3(0.13, 0.08, 0.13) if group != "glass" else Vector3(0.18, 0.08, 0.18)
	d.modulate = Color(0.85, 0.9, 1.0) if group == "glass" else (Color(0.75, 0.72, 0.7) if group == "metal" else Color.WHITE)
	d.upper_fade = 0.2
	d.lower_fade = 0.2
	d.cull_mask = 1
	var y := normal.normalized()
	var x := y.cross(Vector3.UP if absf(y.y) < 0.9 else Vector3.RIGHT).normalized()
	var basis := Basis(x, y, x.cross(y)).rotated(y, randf() * TAU)
	parent.add_child(d)
	d.global_transform = Transform3D(basis, pos)
	_holes.append(d)
	while _holes.size() > PH.IMPACT_HOLE_MAX:
		var old: Node = _holes.pop_front()
		if is_instance_valid(old):
			old.queue_free()
	var tw := d.create_tween()
	tw.tween_interval(PH.IMPACT_HOLE_LIFE)
	tw.tween_property(d, "modulate:a", 0.0, 1.5)
	tw.tween_callback(func() -> void:
		_holes.erase(d)
		d.queue_free())


## A few soft grey puffs rising from the muzzle (or impact dust when given a colour).
static func smoke(parent: Node, at: Vector3, puffs: int, color := Color(0.78, 0.78, 0.76, 0.18)) -> void:
	if _headless():
		return
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.amount = puffs
	p.lifetime = 1.0
	p.explosiveness = 0.85
	p.local_coords = false
	p.direction = Vector3.UP
	p.spread = 30.0
	p.initial_velocity_min = 0.15
	p.initial_velocity_max = 0.45
	p.gravity = Vector3(0, 0.25, 0)
	p.damping_min = 0.4
	p.damping_max = 0.8
	p.scale_amount_min = 0.7
	p.scale_amount_max = 1.2
	var grow := Curve.new()
	grow.add_point(Vector2(0, 0.4))
	grow.add_point(Vector2(1, 1.6))
	p.scale_amount_curve = grow
	p.mesh = _smoke()
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var ramp := Gradient.new()
	ramp.set_color(0, color)
	ramp.set_color(1, Color(color.r, color.g, color.b, 0.0))
	p.color_ramp = ramp
	parent.add_child(p)
	p.global_position = at
	p.emitting = true
	p.finished.connect(p.queue_free)


## One spent case flying out sideways and dropping.
static func casing(parent: Node, at: Vector3, vel: Vector3, color: Color) -> void:
	if _headless():
		return
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.amount = 1
	p.lifetime = 0.7
	p.explosiveness = 1.0
	p.local_coords = false
	p.direction = vel.normalized()
	p.spread = 12.0
	p.initial_velocity_min = vel.length() * 1.6
	p.initial_velocity_max = vel.length() * 2.2
	p.gravity = Vector3(0, -9.8, 0)
	p.angular_velocity_min = 400.0
	p.angular_velocity_max = 900.0
	p.particle_flag_align_y = true
	p.mesh = _casing()
	p.color = color
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(p)
	p.global_position = at
	p.emitting = true
	p.finished.connect(p.queue_free)


static func _vertex_mat(unshaded: bool, metallic := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.metallic = metallic
	m.roughness = 0.4 if metallic > 0.0 else 0.9
	if unshaded:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return m


static func _bit() -> Mesh:
	if _bit_mesh == null:
		var b := BoxMesh.new()
		b.size = Vector3(0.025, 0.025, 0.025)
		b.material = _vertex_mat(false)
		_bit_mesh = b
	return _bit_mesh


static func _spark() -> Mesh:
	if _spark_mesh == null:
		var b := BoxMesh.new()
		b.size = Vector3(0.008, 0.07, 0.008)
		b.material = _vertex_mat(true)
		_spark_mesh = b
	return _spark_mesh


static func _smoke() -> Mesh:
	if _smoke_mesh == null:
		var s := SphereMesh.new()
		s.radius = 0.06
		s.height = 0.12
		s.radial_segments = 8
		s.rings = 4
		var m := _vertex_mat(false)
		m.disable_receive_shadows = true
		s.material = m
		_smoke_mesh = s
	return _smoke_mesh


static func _casing() -> Mesh:
	if _casing_mesh == null:
		var c := CylinderMesh.new()
		c.top_radius = 0.0055
		c.bottom_radius = 0.0065
		c.height = 0.038
		c.radial_segments = 6
		c.rings = 1
		c.material = _vertex_mat(false, 0.8)
		_casing_mesh = c
	return _casing_mesh


## A dark bullet hole with a lighter chipped rim, generated once.
static func _hole_texture() -> Texture2D:
	if _hole_tex != null:
		return _hole_tex
	var n := 64
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	var noise := FastNoiseLite.new()
	noise.seed = 7
	noise.frequency = 0.18
	for y in n:
		for x in n:
			var v := Vector2(x - n * 0.5 + 0.5, y - n * 0.5 + 0.5) / (n * 0.5)
			var r := v.length() + noise.get_noise_2d(x, y) * 0.12
			var c := Color(0, 0, 0, 0)
			if r < 0.28:
				c = Color(0.04, 0.035, 0.03, 1.0)
			elif r < 0.5:
				var t := (r - 0.28) / 0.22
				c = Color(0.18, 0.16, 0.14, (1.0 - t) * 0.85)
			elif r < 0.75:
				var t2 := (r - 0.5) / 0.25
				c = Color(0.3, 0.28, 0.26, (1.0 - t2) * 0.25)
			img.set_pixel(x, y, c)
	img.generate_mipmaps()
	_hole_tex = ImageTexture.create_from_image(img)
	return _hole_tex
