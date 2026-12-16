class_name Fx
extends RefCounted
## Client-side effects (1.22.0): explosion, muzzle flash, travelling tracers, props breaking apart, the
## disguise puff, cracks on a hurt prop, the scanner pulse. Nothing here has collision or touches game
## state. Every texture, mesh and material is made once (`warm`, during the map load) and shared.
##
## A CPUParticles3D is already emitting when add_child() runs, and with explosiveness 1 every particle is
## born right there - at the parent's origin, not where you put the node afterwards. Always start bursts
## through `emit()`, which places the node first.

const STREAK_SHADER := "shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled;
// A ribbon along local Z that always turns its flat side to the camera. UV.y 0 = tail, 1 = head.
uniform vec4 tint : source_color = vec4(1.0, 0.85, 0.4, 1.0);
uniform float width = 0.02;
uniform float fade = 1.0;
void vertex() {
	vec3 axis = normalize((MODELVIEW_MATRIX * vec4(0.0, 0.0, -1.0, 0.0)).xyz);
	vec3 p = (MODELVIEW_MATRIX * vec4(0.0, 0.0, VERTEX.z, 1.0)).xyz;
	vec3 side = normalize(cross(axis, normalize(p)));
	float w = max(width, -p.z * 0.0014);
	p += side * VERTEX.x * w;
	POSITION = PROJECTION_MATRIX * vec4(p, 1.0);
}
void fragment() {
	float across = 1.0 - abs(UV.x * 2.0 - 1.0);
	float along = smoothstep(0.0, 0.9, UV.y) * (1.0 - smoothstep(0.96, 1.0, UV.y));
	ALBEDO = mix(tint.rgb, vec3(1.0), across * across * 0.7 * UV.y) * 1.8;
	ALPHA = across * along * fade * tint.a;
}"

const RING_SHADER := "shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled;
uniform vec4 tint : source_color = vec4(1.0, 0.8, 0.5, 1.0);
uniform float fade = 1.0;
uniform float thick = 0.12;
void fragment() {
	float r = length(UV - vec2(0.5)) * 2.0;
	float band = smoothstep(1.0 - thick * 2.2, 1.0 - thick * 0.4, r) * (1.0 - smoothstep(1.0 - thick * 0.4, 1.0, r));
	ALBEDO = tint.rgb;
	ALPHA = band * fade * tint.a;
}"

const CRACK_SHADER := "shader_type spatial;
render_mode blend_mix, cull_back, shadows_disabled, depth_draw_never;
// Cracks over a hurt prop, projected from three sides in its own space. `amount` 0..1 grows them.
uniform sampler2D crack_tex : filter_linear_mipmap, repeat_enable;
uniform float amount = 0.5;
uniform float fade = 1.0;
uniform float tile = 1.4;
varying vec3 op;
varying vec3 on;
void vertex() {
	op = (MODEL_MATRIX * vec4(VERTEX, 0.0)).xyz;
	on = abs(normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz));
}
void fragment() {
	vec3 w = pow(on, vec3(6.0));
	w /= (w.x + w.y + w.z);
	vec2 c = texture(crack_tex, op.zy * tile).rg * w.x + texture(crack_tex, op.xz * tile).rg * w.y + texture(crack_tex, op.xy * tile).rg * w.z;
	float line = c.r * smoothstep(1.0 - amount, 1.0 - amount + 0.25, c.g);
	ALBEDO = vec3(0.05, 0.04, 0.035);
	ROUGHNESS = 1.0;
	ALPHA = line * fade * 0.9;
}"

const GLOW_SHADER := "shader_type spatial;
render_mode unshaded, blend_add, cull_back, depth_test_disabled, shadows_disabled, depth_draw_never, fog_disabled;
stencil_mode write, compare_always, 7;
// Scanner hit, first pass: the prop's own shape, faintly lit through walls, and marked for the outline.
uniform vec4 tint : source_color = vec4(1.0, 0.82, 0.25, 1.0);
uniform float fade = 1.0;
void fragment() {
	float rim = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 2.5);
	ALBEDO = tint.rgb;
	ALPHA = (0.035 + rim * 0.16) * fade;
}"

const OUTLINE_SHADER := "shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_test_disabled, shadows_disabled, depth_draw_never, fog_disabled;
stencil_mode read, compare_not_equal, 7;
// Scanner hit, second pass: the same shape a few pixels larger, only where the first pass was not.
uniform vec4 tint : source_color = vec4(1.0, 0.85, 0.25, 1.0);
uniform float fade = 1.0;
uniform float pixels = 4.0;
void vertex() {
	vec4 clip = PROJECTION_MATRIX * (MODELVIEW_MATRIX * vec4(VERTEX, 1.0));
	vec2 n = (PROJECTION_MATRIX * vec4(MODELVIEW_NORMAL_MATRIX * NORMAL, 0.0)).xy;
	n = length(n) > 0.0001 ? normalize(n) : vec2(0.0);
	clip.xy += n * pixels * 2.0 / VIEWPORT_SIZE * clip.w;
	POSITION = clip;
}
void fragment() {
	ALBEDO = tint.rgb;
	ALPHA = fade;
}"

const SONAR_SHADER := "shader_type spatial;
render_mode unshaded, blend_add, cull_front, depth_test_disabled, shadows_disabled, depth_draw_never, fog_disabled;
// The scanner's sweep: a band of light at `radius` metres from `centre`, drawn over whatever is there.
uniform sampler2D depth_tex : hint_depth_texture, repeat_disable, filter_nearest;
uniform vec3 centre;
uniform float radius = 1.0;
uniform float fade = 1.0;
uniform vec4 tint : source_color = vec4(1.0, 0.85, 0.3, 1.0);
void fragment() {
	float depth = texture(depth_tex, SCREEN_UV).r;
	vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, depth, 1.0);
	vec3 world = (INV_VIEW_MATRIX * vec4(v.xyz / v.w, 1.0)).xyz;
	float d = radius - distance(world, centre);
	float edge = smoothstep(0.1, 0.0, abs(d)) * 0.9;
	float tail = smoothstep(2.2, 0.0, d) * step(0.0, d);
	float lines = 0.55 + 0.45 * step(0.5, fract(d * 4.0));
	ALBEDO = tint.rgb;
	float near = length(v.xyz / v.w); // (not over our own gun and hands)
	ALPHA = (edge + tail * 0.3 * lines) * fade * smoothstep(0.55, 0.85, near);
}"

static var _tex := {}
static var _mesh := {}
static var _mat := {}
static var _shader := {}
static var _scorches: Array[Node] = []
static var _ribbon: Mesh = null
static var _warmed := -1
static var ambient := 1.0 # how bright smoke and dust look: 1 by day, less at night


static func off() -> bool:
	return DisplayServer.get_name() == "headless"


## Share of the sparks, chips and splinters drawn on Low / Medium / High (never of smoke, see emit).
static func density() -> float:
	return [0.45, 0.75, 1.0][Materials.quality()]


# ------------------------------------------------------------------ shared pieces

static func shader(key: String, code: String) -> Shader:
	if not _shader.has(key):
		var s := Shader.new()
		s.code = code
		_shader[key] = s
	return _shader[key]


static func _noise(freq: float, seed_: int) -> FastNoiseLite:
	var n := FastNoiseLite.new()
	n.seed = seed_
	n.frequency = freq
	n.fractal_octaves = 3
	return n


static func _paint(n: int, f: Callable) -> Texture2D:
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	for y in n:
		for x in n:
			img.set_pixel(x, y, f.call((x + 0.5) / n * 2.0 - 1.0, (y + 0.5) / n * 2.0 - 1.0))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


## Named textures: puff (soft smoke), glow, star0..3 (muzzle flash), scorch, crack, web (glass).
static func tex(key: String) -> Texture2D:
	if _tex.has(key):
		return _tex[key]
	var t: Texture2D
	if key == "puff":
		var n := _noise(2.1, 3)
		t = _paint(64, func(x: float, y: float) -> Color:
			var r := sqrt(x * x + y * y)
			var k := n.get_noise_2d(x, y) * 0.5
			var a := clampf(1.0 - smoothstep(0.15, 0.95, r + k * 0.5), 0.0, 1.0)
			var s := 0.82 + k * 0.5 - y * 0.12
			return Color(s, s, s, a * (0.75 + k)))
	elif key == "glow":
		t = _paint(48, func(x: float, y: float) -> Color:
			var a := clampf(1.0 - sqrt(x * x + y * y), 0.0, 1.0)
			return Color(1, 1, 1, a * a))
	elif key.begins_with("wstar"): # (1.33.0) the same star in white: the wonder weapons' flashes take their own colour from it
		var w := tex(key.substr(1)).get_image()
		for yy in w.get_height():
			for xx in w.get_width():
				var c := w.get_pixel(xx, yy)
				w.set_pixel(xx, yy, Color(1, 1, 1, c.a))
		t = ImageTexture.create_from_image(w)
	elif key.begins_with("star"):
		var i := int(key.substr(4))
		var spikes: int = [5, 6, 4, 7][i]
		var n2 := _noise(1.7, 20 + i)
		t = _paint(64, func(x: float, y: float) -> Color:
			var r := sqrt(x * x + y * y)
			var ang := atan2(y, x)
			var reach := 0.3 + 0.62 * pow(absf(cos(ang * spikes * 0.5 + i)), 5.0) * (0.75 + n2.get_noise_2d(cos(ang), sin(ang)) * 0.9)
			var a := clampf(1.0 - smoothstep(reach * 0.35, reach, r), 0.0, 1.0)
			var core := clampf(1.0 - r * 3.2, 0.0, 1.0)
			return Color(1.0, lerpf(0.62, 1.0, minf(a + core, 1.0)), lerpf(0.2, 0.9, core), a))
	elif key == "scorch":
		var n3 := _noise(2.6, 9)
		t = _paint(96, func(x: float, y: float) -> Color:
			var r := sqrt(x * x + y * y)
			var ang := atan2(y, x)
			var rays := n3.get_noise_2d(cos(ang) * 2.5, sin(ang) * 2.5) * 0.45 + n3.get_noise_2d(x * 3.0, y * 3.0) * 0.25
			var a := clampf(1.0 - smoothstep(0.2, 0.92, r + rays), 0.0, 1.0)
			var s := lerpf(0.02, 0.1, r)
			return Color(s, s * 0.9, s * 0.8, a * 0.88))
	elif key == "crack": # r = crack line, g = when it appears (near a hit point first)
		t = _crack_tex()
	elif key == "web":
		t = _web_tex()
	_tex[key] = t
	return t


static func _stamp(img: Image, p: Vector2, rad: float, c: Color) -> void:
	var n := img.get_width()
	for y in range(floori(p.y - rad), ceili(p.y + rad) + 1):
		for x in range(floori(p.x - rad), ceili(p.x + rad) + 1):
			if Vector2(x, y).distance_to(p) <= rad:
				img.set_pixel(posmod(x, n), posmod(y, n), c)


static func _crack_tex() -> Texture2D:
	var n := 192
	var img := Image.create(n, n, false, Image.FORMAT_RG8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	for s in 5: # five hit points, each with branches that fork and thin out
		var o := Vector2(rng.randf() * n, rng.randf() * n)
		for b in 6:
			var paths: Array = [[o, rng.randf() * TAU, 1.0]]
			while not paths.is_empty():
				var path: Array = paths.pop_back()
				var p: Vector2 = path[0]
				var a: float = path[1]
				var life: float = path[2]
				while life > 0.0:
					_stamp(img, p, lerpf(0.75, 1.7, life), Color(1.0, clampf(life + 0.05, 0.0, 1.0), 0))
					p += Vector2.from_angle(a) * 1.2
					a += rng.randf_range(-0.28, 0.28)
					life -= 0.028
					if rng.randf() < 0.05 and life > 0.3:
						paths.append([p, a + rng.randf_range(0.5, 1.1) * (1.0 if rng.randf() < 0.5 else -1.0), life * 0.7])
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


static func _web_tex() -> Texture2D:
	var n := 96
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var c := Vector2(n, n) * 0.5
	var spokes := 11
	var ends: Array = []
	for i in spokes:
		var a := TAU * (i + rng.randf_range(-0.3, 0.3)) / spokes
		ends.append([a, rng.randf_range(0.55, 0.98)])
		var r := 2.0
		while r < n * 0.5 * float(ends[i][1]) - 1.0:
			_stamp(img, c + Vector2.from_angle(a + sin(r * 0.2) * 0.04) * r, 0.75, Color(0.95, 0.98, 1.0, 1.0 - r / (n * 0.5)))
			r += 0.7
	for web: float in [0.22, 0.42, 0.62]:
		for i in spokes:
			var p0 := c + Vector2.from_angle(float(ends[i][0])) * n * 0.5 * web
			var p1 := c + Vector2.from_angle(float(ends[(i + 1) % spokes][0])) * n * 0.5 * web
			if rng.randf() < 0.75:
				for k in 20:
					_stamp(img, p0.lerp(p1, k / 19.0), 0.72, Color(0.95, 0.98, 1.0, 0.8 - web))
	_stamp(img, c, 3.5, Color(0.05, 0.06, 0.08, 1.0))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


## Billboard quad for particles: "smoke" (lit by the room), "fire" and "glow" (additive).
static func quad(kind: String) -> Mesh:
	if _mesh.has(kind):
		return _mesh[kind]
	var q := QuadMesh.new()
	q.size = Vector2.ONE
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.billboard_keep_scale = true
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = tex("puff")
	m.disable_receive_shadows = true
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if kind == "smoke": # flat cards catch the lamps badly, so smoke is tinted by the map's light instead
		m.albedo_color = Color(ambient, ambient, ambient * 1.04)
		if Materials.quality() >= 1:
			m.proximity_fade_enabled = true
			m.proximity_fade_distance = 0.25
	else:
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.disable_fog = true
		if kind == "glow":
			m.albedo_texture = tex("glow")
	q.material = m
	_mesh[kind] = q
	return q


## Small solid pieces: splinter, chip, shard, scrap, fluff, spark, drop.
static func bit_mesh(style: String) -> Mesh:
	if _mesh.has("bit_" + style):
		return _mesh["bit_" + style]
	var out: PrimitiveMesh
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = style != "spark" # (without it every chip came out far too pale, 1.29.0)
	m.roughness = 0.85
	match style:
		"splinter":
			var p := PrismMesh.new()
			p.size = Vector3(0.018, 0.11, 0.01)
			out = p
		"shard":
			var p2 := PrismMesh.new()
			p2.size = Vector3(0.045, 0.06, 0.004)
			m.roughness = 0.05
			m.metallic_specular = 0.9
			out = p2
		"scrap":
			var b := BoxMesh.new()
			b.size = Vector3(0.05, 0.003, 0.035)
			out = b
		"fluff", "drop":
			var s := SphereMesh.new()
			s.radius = 0.022 if style == "fluff" else 0.01
			s.height = 0.035
			s.radial_segments = 6
			s.rings = 3
			out = s
		"spark":
			var sp := BoxMesh.new()
			sp.size = Vector3(0.007, 0.08, 0.007)
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			out = sp
		_:
			var t := PrismMesh.new()
			t.size = Vector3(0.035, 0.03, 0.028)
			out = t
	# (a spark right at the eye is not a plank)
	m.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA if style == "spark" else BaseMaterial3D.DISTANCE_FADE_PIXEL_DITHER
	m.distance_fade_min_distance = 0.25
	m.distance_fade_max_distance = 0.9 if style != "spark" else 1.6
	out.material = m
	_mesh["bit_" + style] = out
	return out


## Start a one-shot burst that is born at `at`. `o`: amount, exact (ignore quality), life, dir, spread,
## vel (Vector2 min/max), grav (Vector3), damp, scale (Vector2), grow (Vector2 start/end of its size),
## ramp (Array of colours over its life), radius / box (birth area), align (stretch along the flight), spin.
static func emit(parent: Node, at: Vector3, mesh: Mesh, o: Dictionary) -> CPUParticles3D:
	if off() or parent == null:
		return null
	var p := CPUParticles3D.new()
	p.emitting = false # or every particle is born at the parent's origin (see the top of this file)
	p.add_to_group("drifts")
	p.one_shot = true
	p.local_coords = false
	var all_: bool = o.get("exact", false) or mesh == _mesh.get("smoke") # smoke hides people: as thick for everyone (1.28.0)
	p.amount = maxi(1, roundi(float(o.get("amount", 8)) * (1.0 if all_ else density())))
	p.lifetime = float(o.get("life", 0.5))
	p.lifetime_randomness = float(o.get("life_rand", 0.35))
	p.explosiveness = float(o.get("explosive", 1.0))
	p.direction = o.get("dir", Vector3.UP)
	p.spread = float(o.get("spread", 60.0))
	var v: Vector2 = o.get("vel", Vector2(1, 3))
	p.initial_velocity_min = v.x
	p.initial_velocity_max = v.y
	p.gravity = o.get("grav", Vector3(0, -6, 0))
	var damp := float(o.get("damp", 0.0))
	p.damping_min = damp * 0.6
	p.damping_max = damp
	var s: Vector2 = o.get("scale", Vector2(0.6, 1.3))
	p.scale_amount_min = s.x
	p.scale_amount_max = s.y
	if o.has("radius"):
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		p.emission_sphere_radius = float(o["radius"])
	elif o.has("box"):
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		p.emission_box_extents = o["box"]
	if o.has("grow"):
		var g: Vector2 = o["grow"]
		var c := Curve.new()
		c.max_value = maxf(1.0, maxf(g.x, g.y))
		c.add_point(Vector2(0, g.x))
		c.add_point(Vector2(0.3, lerpf(g.x, g.y, 0.6)))
		c.add_point(Vector2(1, g.y))
		p.scale_amount_curve = c
	var cols: Array = o.get("ramp", [Color.WHITE, Color(1, 1, 1, 0)])
	var offs := PackedFloat32Array()
	var pc := PackedColorArray()
	for i in cols.size():
		offs.append(float(i) / maxf(cols.size() - 1, 1))
		pc.append(cols[i])
	var ramp := Gradient.new()
	ramp.offsets = offs
	ramp.colors = pc
	p.color_ramp = ramp
	p.particle_flag_align_y = bool(o.get("align", false))
	if not p.particle_flag_align_y:
		p.angle_min = -180.0
		p.angle_max = 180.0
		var sp := float(o.get("spin", 40.0))
		p.angular_velocity_min = -sp
		p.angular_velocity_max = sp
		if not (mesh is QuadMesh):
			p.particle_flag_rotate_y = true
	p.mesh = mesh
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(p)
	p.global_position = at
	p.emitting = true
	p.finished.connect(p.queue_free)
	return p


static func smoke(parent: Node, at: Vector3, amount: int, size: float, color: Color, life := 1.2, rise := 0.5,
		spread_vel := 0.5) -> void:
	emit(parent, at, quad("smoke"), {"amount": amount, "life": life, "dir": Vector3.UP, "spread": 70.0,
		"vel": Vector2(spread_vel * 0.3, spread_vel), "grav": Vector3(0, rise, 0), "damp": 0.9,
		"scale": Vector2(size * 0.7, size * 1.25), "grow": Vector2(0.45, 1.6), "spin": 35.0,
		"ramp": [Color(color, 0.0), color, Color(color, color.a * 0.55), Color(color, 0.0)]})


static func light(parent: Node, at: Vector3, color: Color, energy: float, reach: float, time: float) -> void:
	if off():
		return
	var l := OmniLight3D.new()
	l.light_color = color
	l.light_energy = energy
	l.omni_range = reach
	parent.add_child(l)
	l.global_position = at
	var tw := l.create_tween()
	tw.tween_property(l, "light_energy", 0.0, time).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.tween_callback(l.queue_free)


## A flat or camera-facing card that grows and fades: flashes and shockwave rings.
static func _card(parent: Node, at: Vector3, mat: Material, from: float, to: float, time: float, flat_: bool,
		param: String) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	if not _mesh.has("card"):
		var q := QuadMesh.new()
		q.size = Vector2.ONE
		_mesh["card"] = q
	mi.mesh = _mesh["card"]
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if flat_:
		mi.rotation.x = -PI * 0.5
	parent.add_child(mi)
	mi.global_position = at
	mi.scale = Vector3.ONE * from
	var tw := mi.create_tween().set_parallel(true)
	tw.tween_property(mi, "scale", Vector3.ONE * to, time).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(mat, param, 0.0, time).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(mi.queue_free)
	return mi


static func ring(parent: Node, at: Vector3, color: Color, radius: float, time: float, thick := 0.12) -> void:
	if off():
		return
	var m := ShaderMaterial.new()
	m.shader = shader("ring", RING_SHADER)
	m.set_shader_parameter("tint", color)
	m.set_shader_parameter("thick", thick)
	m.set_shader_parameter("fade", 1.0)
	_card(parent, at, m, 0.3, radius * 2.0, time, true, "shader_parameter/fade")


static func _flash_mat(t: String, color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.albedo_texture = tex(t)
	m.albedo_color = color
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.billboard_keep_scale = true
	m.disable_fog = true
	return m


# ------------------------------------------------------------------ grenade

## A flashbang's white light (1.32.0): a very bright lamp for a blink, the same on every setting.
static func flash_light(parent: Node, pos: Vector3) -> void:
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.98, 0.92)
	l.light_energy = 14.0
	l.omni_range = 11.0
	l.shadow_enabled = false
	parent.add_child(l)
	l.global_position = pos + Vector3.UP * 0.3
	var tw := l.create_tween()
	tw.tween_property(l, "light_energy", 0.0, 0.3).set_ease(Tween.EASE_OUT)
	tw.tween_callback(l.queue_free)


static func explosion(parent: Node, pos: Vector3) -> void:
	if off():
		return
	var c := pos + Vector3.UP * 0.35
	light(parent, c + Vector3.UP * 0.3, Color(1.0, 0.62, 0.25), 16.0, 15.0, 0.5)
	_card(parent, c, _flash_mat("star%d" % (randi() % 4), Color(1.0, 0.9, 0.7)), 1.2, 5.0, 0.11, false, "albedo_color:a")
	_card(parent, c, _flash_mat("glow", Color(1.0, 0.7, 0.35, 0.8)), 2.0, 6.5, 0.2, false, "albedo_color:a")
	# The ring stops at the blast radius, so it also shows how far the grenade reaches.
	ring(parent, pos + Vector3.UP * 0.06, Color(1.0, 0.82, 0.55, 0.8), PH.GRENADE_RADIUS, 0.32)
	emit(parent, c, quad("fire"), {"amount": 22, "life": 0.5, "spread": 180.0, "vel": Vector2(1.5, 5.5), "damp": 9.0,
		"grav": Vector3(0, 2.0, 0), "radius": 0.25, "scale": Vector2(0.9, 1.9), "grow": Vector2(0.5, 1.3), "spin": 90.0,
		"ramp": [Color(1.0, 0.95, 0.75, 1.0), Color(1.0, 0.6, 0.18, 0.9), Color(0.75, 0.2, 0.04, 0.5), Color(0.2, 0.04, 0.0, 0.0)]})
	smoke(parent, c, 16, 1.5, Color(0.2, 0.19, 0.18, 0.62), 2.0, 0.9, 2.6)
	emit(parent, pos + Vector3.UP * 0.1, quad("smoke"), {"amount": 16, "life": 0.9, "dir": Vector3.UP, "spread": 88.0,
		"vel": Vector2(3.0, 6.0), "damp": 7.0, "grav": Vector3.ZERO, "scale": Vector2(0.5, 0.9), "grow": Vector2(0.5, 1.7),
		"ramp": [Color(0.6, 0.56, 0.5, 0.0), Color(0.6, 0.56, 0.5, 0.4), Color(0.6, 0.56, 0.5, 0.0)]}) # floor dust
	emit(parent, c, bit_mesh("spark"), {"amount": 46, "life": 0.9, "spread": 180.0, "vel": Vector2(4.0, 13.0),
		"grav": Vector3(0, -12, 0), "damp": 2.0, "scale": Vector2(0.8, 2.2), "align": true,
		"ramp": [Color(1.0, 0.95, 0.7), Color(1.0, 0.6, 0.2), Color(0.9, 0.25, 0.05, 0.0)]})
	var bits := FxBits.of(parent)
	for i in roundi(16 * density()):
		var v := Vector3(randf_range(-1, 1), randf_range(0.5, 1.6), randf_range(-1, 1)).normalized() * randf_range(3.0, 7.5)
		bits.add(bit(("chip" if i % 2 else "splinter"), Color(0.2, 0.18, 0.16) * [0.7, 1.1, 1.5][i % 3], randf_range(1.0, 2.2)),
			Transform3D(Basis(), c), v, randf_range(2.0, 3.2))
	scorch(parent, pos)


static func scorch(parent: Node, pos: Vector3) -> void:
	var space: PhysicsDirectSpaceState3D = (parent as Node3D).get_world_3d().direct_space_state
	var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(pos + Vector3.UP * 0.4, pos + Vector3.DOWN * 0.8, PH.LAYER_WORLD))
	if hit.is_empty():
		return
	var d := Decal.new()
	d.texture_albedo = tex("scorch")
	d.size = Vector3(3.2, 0.5, 3.2)
	d.upper_fade = 0.4
	d.lower_fade = 0.4
	d.cull_mask = MapLight.DECALS_ON
	d.rotation.y = randf() * TAU
	parent.add_child(d)
	d.global_position = hit["position"]
	_scorches = _scorches.filter(func(n: Variant) -> bool: return is_instance_valid(n))
	_scorches.append(d)
	if _scorches.size() > 6:
		(_scorches.pop_front() as Node).queue_free()
	var tw := d.create_tween()
	tw.tween_interval(22.0)
	tw.tween_property(d, "modulate:a", 0.0, 3.0)
	tw.tween_callback(d.queue_free)


static func bit(style: String, color: Color, size := 1.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = bit_mesh(style)
	var key := "%s|%s" % [style, Color(snappedf(color.r, 0.08), snappedf(color.g, 0.08), snappedf(color.b, 0.08)).to_html(false)]
	if not _mat.has(key):
		var m: StandardMaterial3D = (mi.mesh as PrimitiveMesh).material.duplicate()
		m.vertex_color_use_as_albedo = false
		m.albedo_color = color
		_mat[key] = m
	mi.material_override = _mat[key]
	mi.scale = Vector3.ONE * size
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


# ------------------------------------------------------------------ guns

## `size` in metres; `dir` = the way the barrel points.
static func muzzle_flash(parent: Node, at: Vector3, dir: Vector3, size: float, big: bool) -> void:
	if off():
		return
	light(parent, at, Color(1.0, 0.76, 0.42), 5.0 if big else 3.0, 6.5 if big else 4.0, 0.07)
	var cam := parent.get_viewport().get_camera_3d()
	for i in 2:
		var m := _flash_mat("star%d" % (randi() % 4), Color(1.0, 0.92, 0.75))
		m.billboard_mode = BaseMaterial3D.BILLBOARD_DISABLED # turned to the camera by hand, for a random roll
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		var mi := _card(parent, at + dir * size * 0.35 * i, m,
			size * (0.75 if i else 1.0) * randf_range(0.85, 1.15), size * 1.25, 0.05, false, "albedo_color:a")
		if cam:
			mi.global_basis = (cam.global_basis.orthonormalized() * Basis(Vector3.BACK, randf() * TAU)).scaled_local(mi.scale)
	if big:
		emit(parent, at, bit_mesh("spark"), {"amount": 10, "life": 0.22, "dir": dir, "spread": 22.0,
			"vel": Vector2(5, 12), "align": true, "ramp": [Color(1.0, 0.9, 0.6), Color(1.0, 0.5, 0.1, 0.0)]})


static func _ribbon_mesh() -> Mesh:
	if _ribbon == null:
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		# local Z runs from +0.5 (tail) to -0.5 (head); X is only the side (-1 / 1).
		a[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3(-1, 0, 0.5), Vector3(1, 0, 0.5), Vector3(1, 0, -0.5), Vector3(-1, 0, -0.5)])
		a[Mesh.ARRAY_TEX_UV] = PackedVector2Array([Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)])
		a[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 0, 2, 3])
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		_ribbon = m
	return _ribbon


## A short bright streak that flies from the muzzle to the hit. `trail` > 0 also leaves a thin line for
## that many seconds (the sniper's: hunters may trace a shot back to the rifle).
static func tracer(parent: Node, from: Vector3, to: Vector3, color: Color, width: float, trail: float) -> void:
	if off():
		return
	var length := from.distance_to(to)
	if length < 0.6:
		return
	var dir := (to - from) / length
	var up := Vector3.RIGHT if absf(dir.y) > 0.99 else Vector3.UP
	var basis := Basis.looking_at(dir, up)
	var streak := minf(length * 0.6, 5.0)
	var node := _ribbon_node(parent, color, width)
	var place := func(d: float) -> void: # d = how far the head has flown
		var head := minf(d, length)
		var tail := maxf(d - streak, 0.0)
		var l := maxf(head - tail, 0.02)
		node.global_transform = Transform3D(basis.scaled_local(Vector3(1, 1, l)), from + dir * (head + tail) * 0.5)
	place.call(0.4)
	var tw := node.create_tween()
	tw.tween_method(place, 0.4, length + streak, (length + streak) / 190.0)
	tw.tween_callback(node.queue_free)
	if trail > 0.0:
		var line := _ribbon_node(parent, Color(color, 0.5), width * 0.8)
		line.global_transform = Transform3D(basis.scaled_local(Vector3(1, 1, length)), (from + to) * 0.5)
		var tl := line.create_tween()
		tl.tween_property(line.material_override, "shader_parameter/fade", 0.0, trail)
		tl.tween_callback(line.queue_free)


static func _ribbon_node(parent: Node, color: Color, width: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = _ribbon_mesh()
	var m := ShaderMaterial.new()
	m.shader = shader("streak", STREAK_SHADER)
	m.set_shader_parameter("tint", color)
	m.set_shader_parameter("width", width)
	m.set_shader_parameter("fade", 1.0)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.extra_cull_margin = 2.0
	parent.add_child(mi)
	return mi


# ------------------------------------------------------------------ props

## Bits of the prop's own material knocked off at a point.
static func prop_bits(parent: Node, at: Vector3, dir: Vector3, id: int, amount: int, speed := 2.6, look: Array = [], size := 1.0, dust := 0.4) -> void:
	if off() or id < 0:
		return
	var col: Color = PropFeel.bit_color(id) if look.is_empty() else look[1]
	var mat := PropFeel.material(id)
	var soft := mat == "cloth" or mat == "paper"
	var back := (Vector3.UP * 0.6 - dir.normalized() * 0.6).normalized()
	emit(parent, at, bit_mesh(PropFeel.bit_style(id) if look.is_empty() else str(look[0])), {"amount": amount, "life": 0.75, "dir": back,
		"spread": 60.0, "vel": Vector2(speed * 0.4, speed), "grav": Vector3(0, -2.2 if soft else -9.0, 0),
		"damp": 2.0 if soft else 0.0, "spin": 500.0, "scale": Vector2(0.6, 1.4) * size,
		"ramp": [col.lightened(0.1), col, col]})
	if mat == "metal":
		emit(parent, at, bit_mesh("spark"), {"amount": amount, "life": 0.3, "dir": back, "spread": 50.0, "vel": Vector2(3, 7),
			"scale": Vector2(0.6, 1.3) * size, "align": true, "ramp": [Color(1.0, 0.9, 0.6), Color(1.0, 0.5, 0.1, 0.0)]})
	if dust > 0.0:
		smoke(parent, at, 3, 0.22 * size, Color(col.lerp(Color(0.8, 0.78, 0.74), 0.7), dust), 0.7, 0.2, 0.5)


## Loads the pieces prop `id` breaks into (1.29.0: cut beforehand, see PropBreak). Keep what comes back for as long as the prop may break.
static func prepare_break(id: int) -> PropBreak.Kit:
	return PropBreak.kit(id)


## Every surface of a prop's look: [its corners, where, its material]. `corners` false = leave them out: the graphics card has to hand them over.
static func _collect(n: Node, xf: Transform3D, out: Array, corners := true) -> void:
	var here := xf
	if n is Node3D:
		here = xf * (n as Node3D).transform
	if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
		var mi := n as MeshInstance3D
		for s in mi.mesh.get_surface_count():
			out.append([mi.mesh.surface_get_arrays(s) if corners else [], here, mi.get_active_material(s)])
	for c in n.get_children():
		_collect(c, here, out, corners)


## Threads still cutting props must finish before the game goes away.
static func shutdown() -> void:
	BreakFallback.shutdown()
	PropBreak.shutdown()


## The dust a breaking prop gives off, and how thick: plaster and wood a little, metal, plastic and glass next to none.
const BREAK_DUST := {
	"wood": Color(0.7, 0.58, 0.42, 0.2), "ceramic": Color(0.82, 0.8, 0.76, 0.22), "plant": Color(0.4, 0.31, 0.22, 0.22), "paper": Color(0.74, 0.66, 0.54, 0.14),
	"cloth": Color(0.78, 0.75, 0.7, 0.16), "glass": Color(0.8, 0.82, 0.82, 0.07), "plastic": Color(0.7, 0.69, 0.67, 0.08), "metal": Color(0.55, 0.53, 0.5, 0.09),
}


## The prop flies apart: its pieces (PropBreak), bits of its material, dust. All of it is gone within about two seconds, so no piece can be
## taken for a prop. `at` = where it was hit (INF = its middle), `dir` = which way the hit went (a blast: from the grenade to the prop),
## `how` = "bullet", "shot" or "blast", `power` 0..1.
static func break_prop(parent: Node, id: int, xf: Transform3D, dir: Vector3, label := 0, at := Vector3.INF, how := "bullet", power := 0.5) -> PropBreak:
	if off() or id < 0:
		return null
	var s := PropLibrary.size(id)
	var c := xf * Vector3(0, s.y * 0.5, 0)
	var span := clampf(s.length() * 0.5, 0.2, 1.4)
	var kit := PropBreak.kit(id)
	var pieces := PropBreak.start(parent, kit, xf, at, dir, how, power, label)
	print("[PH] %s broke into %d pieces" % [PropLibrary.prop_name(id), pieces.count() if pieces else 0])
	# crumbs of whatever the pieces are made of, smaller for small things
	var bits := FxBits.of(parent)
	var size := clampf(s.length() / 1.1, 0.35, 1.0)
	var flat := Vector3(dir.x, 0, dir.z).normalized() * (2.4 if how == "shot" else 1.2)
	for i in roundi(lerpf(10, 22, clampf(span, 0, 1)) * density()):
		var row := PropBreak.crumb(kit, randi())
		var b := bit(row[0], (row[1] as Color).lightened(randf_range(0.0, 0.15)), randf_range(0.5, 1.4) * size)
		b.scale *= Vector3(randf_range(0.6, 1.3), randf_range(0.6, 1.3), randf_range(0.6, 1.3))
		var from: Vector3 = xf * (row[2] as Vector3)
		var v := (from - c) / span * 1.6 + Vector3(randf_range(-1, 1), randf_range(0.2, 1.4), randf_range(-1, 1)) * randf_range(0.9, 2.6) + flat
		bits.add(b, Transform3D(Basis.from_euler(Vector3(randf(), randf(), randf()) * TAU), from), v, randf_range(1.4, 2.0), 0.02, 0.35, 14.0)
	var hit := c if at == Vector3.INF else at
	prop_bits(parent, hit, Vector3.DOWN, id, 18, 4.5, PropBreak.crumb(kit, -1, xf.affine_inverse() * hit), size, 0.0)
	# a breath of dust along its edges and over the floor, of what it is made of: thin, low and soon gone, or it hides the pieces and the person
	var dust: Color = BREAK_DUST.get(PropFeel.material(id), BREAK_DUST["metal"])
	var r := clampf(maxf(s.x, s.z) * 0.5, 0.08, 1.0)
	for low: bool in [true, false]:
		var o := {"amount": 7, "life": 0.5, "dir": Vector3.UP, "spread": 88.0 if low else 60.0, "vel": Vector2(r * 1.2, r * 2.6), "damp": 4.0, "grav": Vector3(0, 0.1, 0),
			"scale": Vector2(r * 0.45, r * 0.8), "grow": Vector2(0.5, 1.5), "spin": 30.0,
			"ramp": [Color(dust, 0.0), dust, Color(dust, dust.a * 0.5), Color(dust, 0.0)], "box": Vector3(s.x * 0.5, 0.02, s.z * 0.5) if low else s * 0.45}
		emit(parent, xf.origin + Vector3.UP * 0.06 if low else c + flat * 0.05, quad("smoke"), o)
	return pieces


## A puff of dust around a prop: the disguise change and a decoy copy splitting off. `look` is the player's puff
## from the locker (Progress.PUFFS, 1.32.0): only colours and a few bits change, never the size or how long it stays.
static func morph_puff(parent: Node, at: Vector3, size: Vector3, look := 0) -> void:
	var r := clampf(maxf(size.x, size.z) * 0.5, 0.12, 1.0)
	var c := Color(0.86, 0.82, 0.74)
	emit(parent, at + Vector3.UP * minf(size.y * 0.25, 0.4), quad("smoke"), {"amount": 9, "life": 0.45, "dir": Vector3.UP, "spread": 85.0,
		"vel": Vector2(r * 1.5, r * 3.2), "damp": 5.0, "grav": Vector3(0, 0.3, 0), "radius": r * 0.5, "scale": Vector2(r * 0.6, r * 1.1),
		"grow": Vector2(0.5, 1.4), "ramp": [Color(c, 0.0), Color(c, 0.5 if look == 0 else 0.3), Color(c, 0.0)]})
	if look <= 0 or look >= PUFF_BITS.size():
		return
	var b: Array = PUFF_BITS[look]
	var ramp: Array = []
	for k: Color in b[0]:
		ramp.append(k)
	emit(parent, at + Vector3.UP * minf(size.y * 0.4, 0.5), quad(str(b[1])), {"amount": 14, "life": 0.45, "dir": Vector3.UP, "spread": 80.0,
		"vel": Vector2(r * 1.6, r * 3.4), "damp": 3.5, "grav": b[2], "radius": r * 0.45, "scale": Vector2(r * 0.12, r * 0.22),
		"grow": Vector2(1.0, 0.6), "ramp": ramp})


## Puffs (1.32.0): [colours over its short life, the little picture, gravity]. Index = Progress.PUFFS.
const PUFF_BITS := [
	[],
	[[Color(1.0, 0.3, 0.45, 0.0), Color(0.2, 0.8, 1.0, 1.0), Color(1.0, 0.9, 0.2, 1.0), Color(0.5, 1.0, 0.4, 0.0)], "spark", Vector3(0, -2.0, 0)], # confetti
	[[Color(1.0, 0.9, 0.5, 0.0), Color(1.0, 0.75, 0.3, 1.0), Color(1.0, 0.4, 0.1, 0.0)], "spark", Vector3(0, -3.5, 0)], # sparks
	[[Color(0.9, 0.5, 0.15, 0.0), Color(0.85, 0.35, 0.1, 1.0), Color(0.6, 0.3, 0.1, 0.0)], "smoke", Vector3(0, -1.0, 0)], # leaves
	[[Color(1, 1, 1, 0.0), Color(0.92, 0.97, 1.0, 1.0), Color(0.85, 0.92, 1.0, 0.0)], "smoke", Vector3(0, -0.6, 0)], # snowflakes
	[[Color(0.7, 0.9, 1.0, 0.0), Color(0.75, 0.95, 1.0, 0.7), Color(0.9, 1.0, 1.0, 0.0)], "smoke", Vector3(0, 0.8, 0)], # bubbles
	[[Color(1.0, 0.85, 0.95, 0.0), Color(1.0, 0.7, 1.0, 1.0), Color(0.7, 0.9, 1.0, 1.0), Color(1, 1, 1, 0.0)], "spark", Vector3(0, -0.8, 0)], # glitter
]


## A ghost was here: a few pale wisps that curl up and are gone.
static func wisp(parent: Node, at: Vector3) -> void:
	emit(parent, at, quad("smoke"), {"amount": 12, "life": 1.5, "dir": Vector3.UP, "spread": 40.0,
		"vel": Vector2(0.25, 0.9), "damp": 0.6, "grav": Vector3(0, 0.35, 0), "radius": 0.3, "scale": Vector2(0.18, 0.5),
		"grow": Vector2(0.4, 1.7), "ramp": [Color(0.72, 0.9, 1.0, 0.0), Color(0.72, 0.9, 1.0, 0.38), Color(0.8, 0.95, 1.0, 0.0)]})


## Tip a prop's look away from a blast and let it spring back. Same curve for real and fake props.
static func rock(vis: Node3D, away: Vector3, amount: float) -> void:
	var parent := vis.get_parent() as Node3D
	var local := parent.global_basis.inverse() * Vector3(away.x, 0, away.z)
	if local.length() < 0.02:
		local = Vector3.RIGHT
	local = local.normalized()
	vis.rotation = Vector3(local.z, 0, -local.x) * amount
	var tw := vis.create_tween()
	tw.tween_property(vis, "rotation", Vector3.ZERO, 0.55).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


## A little dust where something heavy lands or drags.
static func floor_dust(parent: Node, at: Vector3, r: float, strength := 1.0) -> void:
	emit(parent, at + Vector3.UP * 0.04, quad("smoke"), {"amount": 6, "life": 0.6, "dir": Vector3.UP, "spread": 86.0,
		"vel": Vector2(0.4, 1.1) * maxf(r, 0.3) * 2.0, "damp": 3.0, "grav": Vector3(0, 0.15, 0), "radius": r * 0.6,
		"scale": Vector2(0.2, 0.4), "grow": Vector2(0.5, 1.5),
		"ramp": [Color(0.78, 0.74, 0.66, 0.0), Color(0.78, 0.74, 0.66, 0.35 * strength), Color(0.78, 0.74, 0.66, 0.0)]})


## The scanning hunter's own view: the pulse sweeps out over floors and walls.
static func sonar(parent: Node, centre: Vector3, reach: float, time: float) -> void:
	if off():
		return
	var mi := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = reach * 1.5
	s.height = reach * 3.0
	mi.mesh = s
	var m := ShaderMaterial.new()
	m.shader = shader("sonar", SONAR_SHADER)
	m.set_shader_parameter("centre", centre)
	m.set_shader_parameter("radius", 0.0)
	m.set_shader_parameter("fade", 1.0)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	mi.global_position = centre
	var tw := mi.create_tween()
	tw.tween_property(m, "shader_parameter/radius", reach, time)
	tw.tween_property(m, "shader_parameter/fade", 0.0, 0.25)
	tw.parallel().tween_property(m, "shader_parameter/radius", reach * 1.12, 0.25)
	tw.tween_callback(mi.queue_free)


static func overlay(node: Node, mat: Material) -> void:
	if node is MeshInstance3D:
		(node as MeshInstance3D).material_overlay = mat
	for c in node.get_children():
		overlay(c, mat)


static func crack_material() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = shader("crack", CRACK_SHADER)
	m.set_shader_parameter("crack_tex", tex("crack"))
	m.set_shader_parameter("fade", 1.0)
	return m


## The scanner glow: [material, the materials whose "fade" parameter to animate].
static func outline_material() -> Array:
	var m := ShaderMaterial.new()
	m.shader = shader("glowfill", GLOW_SHADER)
	m.set_shader_parameter("fade", 1.0)
	var o := ShaderMaterial.new()
	o.shader = shader("outline", OUTLINE_SHADER)
	o.set_shader_parameter("fade", 1.0)
	o.render_priority = 1
	m.next_pass = o
	return [m, [m, o]]


# ------------------------------------------------------------------ warm-up

## The flash of the Last Stand scope (scope_glint.gd): a star that always faces the camera, `least` of its height or more.
const GLINT_SHADER := "shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, shadows_disabled, depth_draw_never, depth_test_disabled, fog_disabled;
uniform float power = 0.0;
uniform float least = 0.085; // of the picture's height
void vertex() {
	vec4 at = MODELVIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0);
	float tall = max(0.30, -at.z * least / abs(PROJECTION_MATRIX[1][1]));
	at.xy += VERTEX.xy * tall * (0.55 + 0.45 * power);
	POSITION = PROJECTION_MATRIX * at;
}
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float edge = 1.0 - smoothstep(0.75, 1.0, r);
	float core = exp(-r * r * 60.0);
	float rays = exp(-abs(p.y) * 34.0 - abs(p.x) * 3.0) + 0.8 * exp(-abs(p.x) * 34.0 - abs(p.y) * 3.6);
	vec2 q = vec2(p.x + p.y, p.x - p.y) * 0.7071;
	rays += 0.35 * (exp(-abs(q.y) * 40.0 - abs(q.x) * 7.0) + exp(-abs(q.x) * 40.0 - abs(q.y) * 7.0));
	float halo = exp(-r * r * 9.0) * 0.6;
	float bright = clamp(core * 1.6 + rays, 0.0, 1.0);
	ALBEDO = mix(vec3(0.25, 0.62, 1.0), vec3(1.0), bright) * (1.0 + bright);
	ALPHA = clamp(bright + halo, 0.0, 1.0) * edge * power;
}"


## Make everything above before anybody needs it, and draw one of each (tiny) in front of the camera for a
## few frames while the map loads, so the first shot or blast of a round does not stutter.
static func warm(parent: Node3D, night := false) -> void:
	ambient = 0.34 if night else 0.95
	if _mesh.has("smoke"):
		((_mesh["smoke"] as QuadMesh).material as StandardMaterial3D).albedo_color = Color(ambient, ambient, ambient * 1.04)
	if off():
		return
	PropBreak._insides() # (shutdown lets go of it, so every game has to fetch it again)
	if _warmed == Materials.quality():
		return
	_warmed = Materials.quality()
	Sfx.ready_for_fight()
	for k in ["smoke", "fire", "glow"]:
		_mesh.erase(k) # quality may have changed the materials
	for t in ["puff", "glow", "star0", "star1", "star2", "star3", "scorch", "crack", "web"]:
		tex(t)
	var holder := Node3D.new()
	holder.name = "FxWarm"
	parent.add_child(holder)
	var cam := parent.get_viewport().get_camera_3d()
	var at := (cam.global_transform * Vector3(0, 0, -2.0)) if cam else Vector3(0, 1.5, 0)
	var x := 0.0
	for style in ["splinter", "shard", "scrap", "fluff", "spark", "chip", "drop"]:
		var b := bit(style, Color(0.5, 0.5, 0.5), 0.02)
		holder.add_child(b)
		b.global_position = at + Vector3(x, 0, 0)
		x += 0.01
	var tiny := {"amount": 1, "exact": true, "life": 0.4, "vel": Vector2.ZERO, "scale": Vector2(0.01, 0.01)}
	for kind in ["smoke", "fire", "glow"]:
		emit(holder, at, quad(kind), tiny)
	emit(holder, at, bit_mesh("spark"), tiny.merged({"align": true}))
	emit(holder, at, bit_mesh("chip"), tiny)
	ring(holder, at, Color(1, 1, 1, 0.02), 0.02, 0.4)
	_card(holder, at, _flash_mat("star0", Color(1, 1, 1, 0.02)), 0.01, 0.01, 0.4, false, "albedo_color:a")
	var line := _ribbon_node(holder, Color(1, 1, 1, 0.02), 0.001)
	line.global_position = at
	for m: Material in [crack_material(), outline_material()[0]]:
		var mi := MeshInstance3D.new()
		mi.mesh = PropLibrary.part_mesh("box", Vector3.ONE)
		mi.material_overlay = m
		holder.add_child(mi)
		mi.global_transform = Transform3D(Basis.from_scale(Vector3.ONE * 0.01), at)
	PropBreak.warm(holder, at)
	# the Last Stand sniper comes in the middle of a fight: their model, clothes and rifle are loaded by then
	var sniper := PropLibrary.make_laststand_visual()
	holder.add_child(sniper)
	sniper.global_transform = Transform3D(Basis.from_scale(Vector3.ONE * 0.01), at)
	var glint := MeshInstance3D.new() # (and the flash of its scope)
	glint.mesh = QuadMesh.new()
	glint.material_override = ShaderMaterial.new()
	(glint.material_override as ShaderMaterial).shader = shader("scope_glint", GLINT_SHADER)
	(glint.material_override as ShaderMaterial).set_shader_parameter("power", 0.02)
	holder.add_child(glint)
	glint.global_position = at
	for slot in PropLibrary.HUNTER_MODELS.size() + 1: # and whoever falls out of the first prop that is found, already fading (compiling that look took a second in a test)
		var who := PropLibrary.make_lobby_visual(slot)
		holder.add_child(who)
		who.mesh.transparency = 0.5
		Hats.on_person(who, who.sk, who.mesh, 1) # (finding the top of a head takes a while, once)
		who.global_transform = Transform3D(Basis.from_scale(Vector3.ONE * 0.01), at)
	for id in range(1, Progress.HATS.size()): # some hats take 30 ms to make
		var hat := Hats.make(id)
		if hat:
			holder.add_child(hat)
			hat.global_transform = Transform3D(Basis.from_scale(Vector3.ONE * 0.01), at)
	var tw := holder.create_tween()
	tw.tween_interval(0.6)
	tw.tween_callback(holder.queue_free)
