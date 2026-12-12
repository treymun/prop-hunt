class_name MapSky
extends MeshInstance3D
## Drifting clouds by day, the moon, stars and thin cloud at night, a closed grey sky in rain and snow
## (1.22.0). A dome drawn in front of the plain sky colours, so the sky's own light and reflections are
## not redrawn every frame. It moves with the camera. Pure decoration.

const CODE := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix, shadows_disabled, fog_disabled, world_vertex_coords;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform float cover = 0.45;     // how much of the sky is cloud
uniform float thick = 0.9;      // how solid a cloud is
uniform float drift = 0.004;
uniform float night = 0.0;
uniform vec3 lit : source_color = vec3(1.0);
uniform vec3 shade : source_color = vec3(0.72, 0.78, 0.88);
uniform vec3 moon_dir = vec3(0.3, 0.6, 0.5);
varying vec3 dir;
void vertex() {
	dir = normalize(VERTEX - NODE_POSITION_WORLD);
	VERTEX = CAMERA_POSITION_WORLD + dir * 900.0;
}
float hash(vec3 p) { p = fract(p * 0.3183099 + 0.1); p *= 17.0; return fract(p.x * p.y * p.z * (p.x + p.y + p.z)); }
void fragment() {
	vec3 d = normalize(dir);
	float up = max(d.y, 0.0);
	// a flat layer of cloud seen from below, fading into the haze at the horizon
	vec2 uv = d.xz / (up + 0.22) * 0.16;
	vec2 w = vec2(TIME * drift, TIME * drift * 0.35);
	float n = texture(noise, uv + w).r * 0.62 + texture(noise, uv * 2.7 - w * 0.6).r * 0.27 + texture(noise, uv * 7.1 + w).r * 0.11;
	float c = smoothstep(1.0 - cover, 1.0 - cover + 0.22, n);
	float deep = smoothstep(1.0 - cover + 0.04, 1.0 - cover + 0.4, n);
	float a = c * thick * smoothstep(0.02, 0.2, d.y);
	vec3 col = mix(lit, shade, deep * 0.85);
	if (night > 0.5) {
		float clear = 1.0 - a;
		vec3 q = d * 110.0;
		vec3 cell = floor(q);
		float h = hash(cell);
		float star = step(0.985, h) * smoothstep(0.42, 0.05, length(fract(q) - 0.5)) * (0.45 + 0.55 * fract(h * 931.0));
		star *= 0.8 + 0.2 * sin(TIME * (1.0 + 3.0 * fract(h * 77.0)) + h * 50.0);
		star *= smoothstep(0.02, 0.25, d.y);
		float m = dot(d, normalize(moon_dir));
		float disc = smoothstep(0.9991, 0.99935, m);
		float spots = texture(noise, d.xy * 6.0).r;
		float halo = pow(max(m, 0.0), 90.0) * 0.3 + pow(max(m, 0.0), 700.0) * 0.35;
		vec3 glow = vec3(0.45, 0.55, 0.8) * halo;
		float body = clamp(max(star, disc), 0.0, 1.0);
		vec3 sky = mix(glow / max(halo, 0.001), disc > 0.5 ? vec3(0.92, 0.94, 1.0) * (0.75 + spots * 0.6) : vec3(0.85, 0.9, 1.0), body);
		float sa = clamp(max(body, halo), 0.0, 1.0) * clear;
		col += vec3(0.35, 0.42, 0.6) * halo * 1.6; // cloud lit from behind near the moon
		float total = clamp(sa + a, 0.0, 1.0);
		ALBEDO = (sky * sa + col * a) / max(total, 0.001);
		ALPHA = total;
	} else {
		ALBEDO = col;
		ALPHA = a;
	}
}
"""

static var _tex: Texture2D = null


static func make(map: Node3D) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var s := MapSky.new()
	s.name = "CloudDome"
	var m := SphereMesh.new()
	m.radius = 10.0
	m.height = 20.0
	m.radial_segments = 48
	m.rings = 24
	s.mesh = m
	var mat := ShaderMaterial.new()
	mat.shader = Fx.shader("sky_dome", CODE)
	mat.set_shader_parameter("noise", noise_tex())
	mat.render_priority = -120 # behind every window pane
	s.material_override = mat
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	s.custom_aabb = AABB(Vector3.ONE * -900.0, Vector3.ONE * 1800.0)
	map.add_child(s)


static func noise_tex() -> Texture2D:
	if _tex == null:
		var n := FastNoiseLite.new()
		n.seed = 77
		n.frequency = 0.012
		n.fractal_octaves = 5
		var img := n.get_seamless_image(256, 256, false, false, 0.25, true)
		img.generate_mipmaps()
		_tex = ImageTexture.create_from_image(img)
	return _tex


## Clouds for this time of day and weather; called with every sky restyle.
static func style(map: Node3D, d: Dictionary, night: bool, weather: int) -> void:
	var s := map.get_node_or_null("CloudDome") as MapSky
	if s == null:
		return
	var m := s.material_override as ShaderMaterial
	var wet := weather != PH.WEATHER_OFF
	var horizon: Color = d["sky_horizon"]
	var lit := Color(1, 1, 1).lerp(horizon, 0.25)
	var shade := Color(0.66, 0.73, 0.84).lerp(horizon, 0.35)
	if weather == PH.WEATHER_RAIN:
		lit = Color(0.5, 0.54, 0.6)
		shade = Color(0.3, 0.33, 0.39)
	elif weather == PH.WEATHER_SNOW:
		lit = Color(0.78, 0.81, 0.86)
		shade = Color(0.6, 0.64, 0.7)
	if night:
		lit = lit * Color(0.16, 0.19, 0.27)
		shade = shade * Color(0.08, 0.1, 0.15)
	m.set_shader_parameter("lit", lit)
	m.set_shader_parameter("shade", shade)
	m.set_shader_parameter("cover", 0.78 if wet else (0.42 if night else 0.5))
	m.set_shader_parameter("thick", 0.95 if wet else (0.8 if night else 0.88))
	m.set_shader_parameter("drift", 0.009 if wet else 0.004)
	m.set_shader_parameter("night", 1.0 if night else 0.0)
	# the moon stands where the moonlight comes from
	m.set_shader_parameter("moon_dir", Basis.from_euler(Vector3(deg_to_rad(-62), deg_to_rad(-40), 0)).z)
