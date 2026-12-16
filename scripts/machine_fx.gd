class_name MachineFx
extends Node3D
## The show around the Zombies machines (1.31.0): motes of the drink's colour rising round its machine, a pool of its light on
## the floor, a halo over it and something of its own (steam off the tea, bubbles up the cola, speed streaks off the fizz, rings of
## the buddy's juice, double sparks off the shot, embers off the ginger), a burst when somebody buys; lightning between the Gun
## Forge's orbs, embers from its grates, mist in its chamber, steam when its hammer comes down.
## Fixed numbers of everything: Low, Medium and High show the same. Only built in a window (HordeShop._stand).

const LIFE := 0.12 # s a bolt of lightning lasts

var kind := "" # the drink's key (Perks), or "forge"
var color := Color.WHITE
var beat := 1.0 # HordeShop: how strongly it glows now (breath, song, nothing left = almost 0)
var busy := false # the forge: at work
var hit := 0.0 # ...the hammer just came down (1 = now)
var gun_at := Vector3.INF # ...where the forged gun floats (its own space), INF = none
var orbs: Array = [] # ...the two glass balls
var chamber := Vector3.ZERO # ...where the gun lies inside
var model: Node3D # the machine itself (it gulps when somebody buys)

var _t := 0.0
var _on_floor: Array[MeshInstance3D] = [] # the pool and the ring: lifted onto the floor one sees once we know where we stand
var _next := 1.0 # s until its next puff, ring or spark
var _halo: StandardMaterial3D
var _pool: StandardMaterial3D
var _aura: StandardMaterial3D
var _sigil: ShaderMaterial
var _bolts: Array = [] # [from, to, s left, width, seed]
var _sky: MeshInstance3D # the lightning
var _sky_mesh: ImmediateMesh
var _sky_mat: StandardMaterial3D
var _bolt_t := 0.0
var _rng := RandomNumberGenerator.new()


func setup(what: String, c: Color) -> void:
	kind = what
	color = c
	_rng.seed = hash(what) + 7
	_next = _rng.randf_range(0.5, 2.5)
	if what == "forge":
		_set_forge()
		return
	_pool = _flat(Vector3(0, 0.0, -0.55), 3.2, Color(c, 0.5))
	_sigil = _ring(Vector3(0, 0.0, -0.42), 2.3, c)
	_aura = _card(Vector3(0, 1.15, 0.08), 1.0, Color(c, 0.12), Vector2(1.7, 2.9))
	_halo = _card(Vector3(0, 1.98, -0.05), 1.7, Color(c, 0.3))
	_motes(Vector3(0, 1.05, -0.2), Vector3(0.55, 0.8, 0.45), 26, 3.2, Vector2(0.04, 0.1), Vector3(0, 0.26, 0), Color(c.lightened(0.2) * 2.0, 1.0))
	match what:
		"tea": # steam off the top, as from a pot
			_puffs(Vector3(0, 1.96, -0.12), Vector3(0.18, 0.02, 0.12), 10, 2.8, Vector2(0.22, 0.42), Color(1.0, 0.96, 0.92, 0.34))
		"cola": # bubbles racing up its front
			_motes(Vector3(0, 0.95, -0.47), Vector3(0.3, 0.45, 0.03), 34, 1.3, Vector2(0.02, 0.045), Vector3(0, 1.4, 0), Color(0.75, 1.0, 0.8, 1.0) * 2.2)
		"fizz": # streaks shooting up the sides
			_streaks(Vector3(0, 0.6, -0.2), Vector3(0.5, 0.25, 0.35), 16, 0.75, Color(c.lightened(0.3) * 3.2, 1.0))
		"tonic": # (1.33.0) pink bubbles rising slowly behind the glass, among the bottles
			_motes(Vector3(-0.05, 0.95, -0.31), Vector3(0.17, 0.36, 0.03), 22, 2.4, Vector2(0.015, 0.035), Vector3(0, 0.45, 0), Color(1.0, 0.45, 0.75, 1.0) * 2.0)
		"boom": # embers and a breath of smoke
			_motes(Vector3(0, 1.9, -0.1), Vector3(0.25, 0.05, 0.2), 20, 2.0, Vector2(0.025, 0.06), Vector3(0, 0.6, 0), Color(2.2, 0.75, 0.3, 1.0))
	_sky_setup()


func _set_forge() -> void:
	_pool = _flat(Vector3(0.05, 0.0, -0.7), 3.0, Color(color, 0.32))
	_sigil = _ring(Vector3(0.05, 0.0, -0.62), 2.9, color)
	for x: float in [0.43, -0.29]: # embers out of the two red grates
		_motes(Vector3(x, 0.26, -0.39), Vector3(0.09, 0.05, 0.01), 7, 1.8, Vector2(0.012, 0.03), Vector3(0, 0.7, -0.05), Color(2.2, 0.75, 0.2, 1.0))
	_puffs(chamber + Vector3(0, 0.05, 0), Vector3(0.3, 0.02, 0.08), 6, 2.2, Vector2(0.14, 0.26), Color(0.62, 0.32, 1.0, 0.18), true)
	_sky_setup()


func _process(delta: float) -> void:
	if _t == 0.0: # (tiles, carpet and planks lie a little over the floor people walk on: MapBuilder.floor_over)
		for mi in _on_floor:
			mi.position.y = MapBuilder.floor_over(global_position) + (0.012 if mi.mesh is PlaneMesh and mi.material_override is ShaderMaterial else 0.008)
	_t += delta
	var k := clampf(beat, 0.0, 2.0)
	if _pool != null:
		_pool.albedo_color.a = (0.32 if kind == "forge" else 0.5) * k * (1.0 + (0.8 * hit if kind == "forge" else 0.0))
	if _sigil != null:
		_sigil.set_shader_parameter("beat", k * (1.0 + 1.5 * hit + (0.6 if busy else 0.0)))
		_sigil.set_shader_parameter("spin", _t * (0.9 if busy else 0.3))
	if _aura != null:
		_aura.albedo_color.a = 0.12 * k
	if _halo != null:
		_halo.albedo_color.a = 0.3 * k * (0.85 + 0.15 * sin(_t * 2.6))
	_next -= delta
	if _next <= 0.0 and k > 0.2:
		_now_and_then()
	if kind == "forge":
		_forge_bolts(delta)
	_draw_bolts(delta)


## What a machine does every few seconds.
func _now_and_then() -> void:
	_next = _rng.randf_range(1.6, 3.4)
	var game := get_tree().current_scene
	match kind:
		"juice": # a ring of help on the floor
			Fx.ring(self, to_global(Vector3(0, 0.03, -0.55)), Color(color.lightened(0.3), 0.8), 1.1, 1.3, 0.06)
			_next = 2.4
		"shot": # two quick bursts of sparks off the top, one after the other
			for d: float in [0.0, 0.14]:
				get_tree().create_timer(d).timeout.connect(func() -> void:
					if is_inside_tree():
						_spark_burst(to_global(Vector3(_rng.randf_range(-0.25, 0.25), 1.93, -0.1)), 9, color.lightened(0.3) * 2.4))
		"static": # (1.33.0) the coil throws arcs at the glass globe beside it (both measured on the model's front)
			for d: float in [0.0, 0.09, 0.2]:
				get_tree().create_timer(d).timeout.connect(func() -> void:
					if is_inside_tree():
						_bolt(Vector3(0.127, 1.9, 0.0), Vector3(-0.113 + _rng.randf_range(-0.04, 0.04), 1.8 + _rng.randf_range(-0.05, 0.05), 0.0), 0.014))
			_next = _rng.randf_range(0.8, 2.0)
		"boom":
			Fx.smoke(game if game != null else self, to_global(Vector3(0, 1.95, -0.1)), 2, 0.35, Color(0.4, 0.32, 0.45, 0.3), 1.6, 0.4)
		"forge": # the orbs crackle down their coils
			for o: Vector3 in orbs:
				if _rng.randf() < 0.7:
					_bolt(o + Vector3(0, -0.07, 0), o + Vector3(_rng.randf_range(-0.06, 0.06), -_rng.randf_range(0.2, 0.55), _rng.randf_range(-0.04, 0.04)), 0.016)
			_next = _rng.randf_range(0.35, 1.3) / (2.5 if busy else 1.0)
		_:
			pass
	if kind != "forge" and _rng.randf() < 0.8: # a little crackle off its top light
		_bolt(Vector3(_rng.randf_range(-0.3, 0.3), 1.9, -0.25), Vector3(_rng.randf_range(-0.35, 0.35), _rng.randf_range(1.4, 1.75), -0.32), 0.012)


func _forge_bolts(delta: float) -> void:
	if orbs.size() < 2:
		return
	_bolt_t -= delta
	if busy and _bolt_t <= 0.0: # an arc between the orbs all the while it works, and down onto the gun
		_bolt_t = 0.05
		var a: Vector3 = orbs[0]
		var b: Vector3 = orbs[1]
		_bolt(a + (b - a).normalized() * 0.08, b + (a - b).normalized() * 0.08, 0.03, 0.08)
		if _rng.randf() < 0.35:
			_bolt(orbs[_rng.randi() % 2], chamber + Vector3(_rng.randf_range(-0.25, 0.25), 0.15, 0), 0.02, 0.1)
	if gun_at != Vector3.INF and _bolt_t <= 0.0: # the forged gun is charged from the orbs now and then
		_bolt_t = _rng.randf_range(0.25, 0.7)
		_bolt(orbs[_rng.randi() % 2], gun_at + Vector3(_rng.randf_range(-0.25, 0.25), _rng.randf_range(-0.05, 0.08), 0), 0.018, 0.1)


## The forge's hammer comes down: lightning from both orbs onto the gun, and steam out of the press.
func strike() -> void:
	for o: Vector3 in orbs:
		_bolt(o, chamber + Vector3(_rng.randf_range(-0.2, 0.2), 0.1, 0), 0.035, 0.16)
	Fx.smoke(get_tree().current_scene, to_global(Vector3(0.05, 1.05, -0.15)), 4, 0.3, Color(0.9, 0.9, 0.95, 0.28), 1.1, 0.6, 0.9)


## A purchase: a burst of its colour, a ring on the floor, a flash, and the machine gulps.
func bought() -> void:
	var game := get_tree().current_scene
	var c := color
	var at := to_global(Vector3(0, 1.1, -0.45))
	Fx.emit(game, at, Fx.quad("glow"), {"amount": 40, "exact": true, "life": 1.2, "dir": Vector3.UP, "spread": 80.0, "vel": Vector2(1.2, 3.6),
		"grav": Vector3(0, -1.5, 0), "damp": 1.4, "scale": Vector2(0.05, 0.14), "radius": 0.3,
		"ramp": [c.lightened(0.5) * 3.0, c * 2.0, Color(c, 0.0)]})
	Fx.ring(game, to_global(Vector3(0, 0.04, -0.6)), Color(c.lightened(0.3), 1.0), 1.8, 0.7, 0.1)
	Fx.light(game, at, c.lightened(0.2), 3.0, 5.0, 0.7)
	for i in 3: # (and a crackle of its own lightning)
		_bolt(Vector3(_rng.randf_range(-0.35, 0.35), 1.85, -0.3), Vector3(_rng.randf_range(-0.4, 0.4), _rng.randf_range(0.6, 1.3), -0.5), 0.02, 0.2)
	if model != null:
		var tw := model.create_tween()
		tw.tween_property(model, "scale", Vector3(1.035, 0.97, 1.035), 0.08).set_trans(Tween.TRANS_QUAD)
		tw.tween_property(model, "scale", Vector3.ONE, 0.4).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


# ------------------------------------------------------------------ pieces

func _flat(at: Vector3, size: float, c: Color) -> StandardMaterial3D:
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(size, size)
	mi.mesh = pm
	var m := _glow_mat(c)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = at
	add_child(mi)
	_on_floor.append(mi)
	return m


## A glow that always faces the camera; `tall` = an upright one (it only turns round its own up).
func _card(at: Vector3, size: float, c: Color, tall := Vector2.ZERO) -> StandardMaterial3D:
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = tall if tall != Vector2.ZERO else Vector2(size, size)
	mi.mesh = q
	var m := _glow_mat(c)
	m.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y if tall != Vector2.ZERO else BaseMaterial3D.BILLBOARD_ENABLED
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = at
	add_child(mi)
	return m


## A slowly turning ring of light on the floor: two rings, dashes running round between them and dots the other way.
func _ring(at: Vector3, size: float, c: Color) -> ShaderMaterial:
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(size, size)
	mi.mesh = pm
	var m := ShaderMaterial.new()
	m.shader = Fx.shader("machine_ring", """shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled;
uniform vec4 tint : source_color = vec4(1.0);
uniform float beat = 1.0;
uniform float spin = 0.0;
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = atan(p.y, p.x);
	float outer = smoothstep(0.016, 0.0, abs(r - 0.8));
	float inner = smoothstep(0.01, 0.0, abs(r - 0.68));
	float band = smoothstep(0.685, 0.7, r) * smoothstep(0.785, 0.77, r);
	float dash = step(fract((a - spin) * 18.0 / 6.2832), 0.5) * band * 0.4;
	float cell = (fract((a + spin * 1.7) * 9.0 / 6.2832) - 0.5) * 6.2832 / 9.0 * 0.52;
	float dots = smoothstep(0.03, 0.012, length(vec2(cell, r - 0.52)));
	float tick = smoothstep(0.012, 0.0, abs(r - 0.42)) * step(fract((a + spin * 0.6) * 3.0 / 6.2832), 0.7) * 0.6;
	float soft = pow(clamp(1.0 - abs(r - 0.74) * 4.0, 0.0, 1.0), 2.0) * 0.18;
	ALBEDO = tint.rgb * (outer + inner * 0.7 + dash + dots * 0.85 + tick + soft) * beat * 1.6;
}""")
	m.set_shader_parameter("tint", c.lightened(0.15))
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = at
	add_child(mi)
	_on_floor.append(mi)
	return m


func _glow_mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_texture = Fx.tex("glow")
	m.albedo_color = c
	m.disable_fog = true
	m.disable_receive_shadows = true
	return m


func _emitter(at: Vector3, box: Vector3, amount: int, life: float, mesh: Mesh) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = amount
	p.lifetime = life
	p.lifetime_randomness = 0.3
	p.preprocess = life
	p.local_coords = true
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = box
	p.mesh = mesh
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.position = at
	add_child(p)
	return p


func _ramp(c: Color, a := 1.0) -> Gradient:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.2, 0.75, 1.0])
	g.colors = PackedColorArray([Color(c, 0.0), Color(c, a), Color(c, a * 0.6), Color(c, 0.0)])
	return g


func _motes(at: Vector3, box: Vector3, amount: int, life: float, size: Vector2, rise: Vector3, c: Color) -> void:
	var p := _emitter(at, box, amount, life, Fx.quad("glow"))
	p.direction = rise.normalized() if rise.length() > 0.0 else Vector3.UP
	p.spread = 25.0
	p.initial_velocity_min = rise.length() * 0.6
	p.initial_velocity_max = rise.length() * 1.2
	p.gravity = Vector3.ZERO
	p.scale_amount_min = size.x
	p.scale_amount_max = size.y
	p.color_ramp = _ramp(c)


func _puffs(at: Vector3, box: Vector3, amount: int, life: float, size: Vector2, c: Color, still := false) -> void:
	var p := _emitter(at, box, amount, life, Fx.quad("smoke"))
	p.direction = Vector3.UP
	p.spread = 20.0
	p.initial_velocity_min = 0.03 if still else 0.15
	p.initial_velocity_max = 0.08 if still else 0.35
	p.gravity = Vector3(0, 0.0 if still else 0.12, 0)
	p.damping_min = 0.1
	p.damping_max = 0.2
	p.angle_min = -180.0
	p.angle_max = 180.0
	p.angular_velocity_min = -20.0
	p.angular_velocity_max = 20.0
	p.scale_amount_min = size.x
	p.scale_amount_max = size.y
	var grow := Curve.new()
	grow.add_point(Vector2(0, 0.5))
	grow.add_point(Vector2(1, 1.0))
	p.scale_amount_curve = grow
	p.color_ramp = _ramp(c, c.a)
	p.color = Color(1, 1, 1, 1)


func _streaks(at: Vector3, box: Vector3, amount: int, life: float, c: Color) -> void:
	var p := _emitter(at, box, amount, life, Fx.bit_mesh("spark"))
	p.direction = Vector3.UP
	p.spread = 6.0
	p.initial_velocity_min = 1.4
	p.initial_velocity_max = 2.4
	p.gravity = Vector3.ZERO
	p.particle_flag_align_y = true
	p.scale_amount_min = 0.7
	p.scale_amount_max = 1.3
	p.color_ramp = _ramp(c)


func _spark_burst(at: Vector3, many: int, c: Color) -> void:
	Fx.emit(get_tree().current_scene, at, Fx.bit_mesh("spark"), {"amount": many, "exact": true, "life": 0.45, "dir": Vector3.UP, "spread": 70.0,
		"vel": Vector2(1.0, 2.8), "grav": Vector3(0, -7, 0), "scale": Vector2(0.4, 0.8), "align": true, "ramp": [c, Color(c, 0.0)]})


# ------------------------------------------------------------------ lightning: ribbons that face the camera, redrawn every frame

func _sky_setup() -> void:
	_sky_mesh = ImmediateMesh.new()
	_sky = MeshInstance3D.new()
	_sky.mesh = _sky_mesh
	_sky.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_sky.extra_cull_margin = 4.0
	_sky_mat = StandardMaterial3D.new()
	_sky_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_sky_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_sky_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_sky_mat.vertex_color_use_as_albedo = true
	_sky_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_sky_mat.disable_fog = true
	add_child(_sky)


func _bolt(from: Vector3, to: Vector3, width: float, life := LIFE) -> void:
	if _bolts.size() < 24:
		_bolts.append([from, to, life, width, _rng.randi()])


func _draw_bolts(delta: float) -> void:
	if _sky_mesh == null:
		return
	_sky_mesh.clear_surfaces()
	for b: Array in _bolts:
		b[2] = float(b[2]) - delta
	_bolts = _bolts.filter(func(b: Array) -> bool: return float(b[2]) > 0.0)
	var cam := get_viewport().get_camera_3d()
	if _bolts.is_empty() or cam == null:
		return
	var eye := to_local(cam.global_position)
	var hot := Color(color.lightened(0.55) * 3.0, 1.0) if kind != "forge" else Color(1.9, 1.3, 3.4, 1.0)
	_sky_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES, _sky_mat)
	for b: Array in _bolts:
		var pts := _jag(b[0], b[1], int(b[4]) + int(_t * 30.0)) # (it flickers into a new shape 30 times a second)
		var fade := clampf(float(b[2]) / 0.06, 0.0, 1.0)
		_strip(pts, eye, float(b[3]) * 3.0, Color(hot * 0.35, 0.35 * fade))
		_strip(pts, eye, float(b[3]), Color(hot, fade))
	_sky_mesh.surface_end()


func _jag(a: Vector3, b: Vector3, s: int) -> PackedVector3Array:
	var r := RandomNumberGenerator.new()
	r.seed = s
	var pts := PackedVector3Array([a, b])
	var amp := a.distance_to(b) * 0.22
	for level in 4:
		var next := PackedVector3Array()
		for i in pts.size() - 1:
			next.append(pts[i])
			next.append((pts[i] + pts[i + 1]) * 0.5 + Vector3(r.randf_range(-1, 1), r.randf_range(-1, 1), r.randf_range(-1, 1)) * amp)
		next.append(pts[pts.size() - 1])
		pts = next
		amp *= 0.5
	return pts


func _strip(pts: PackedVector3Array, eye: Vector3, w: float, c: Color) -> void:
	for i in pts.size() - 1:
		var a := pts[i]
		var b := pts[i + 1]
		var side := (b - a).cross(eye - a).normalized() * w * 0.5
		_sky_mesh.surface_set_color(c)
		_sky_mesh.surface_add_vertex(a - side)
		_sky_mesh.surface_add_vertex(a + side)
		_sky_mesh.surface_add_vertex(b + side)
		_sky_mesh.surface_add_vertex(a - side)
		_sky_mesh.surface_add_vertex(b + side)
		_sky_mesh.surface_add_vertex(b - side)
