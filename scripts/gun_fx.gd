class_name GunFx
## Client-side gun effects (quality pass 6): bullet impacts per surface with fading holes,
## muzzle smoke and ejected casings. Shared meshes and materials are built once.

# group -> [bit colour, bit style, amount, speed, dust colour (alpha = how much), sparks, hole texture, hole size]
const IMPACTS := {
	"concrete": [Color(0.62, 0.6, 0.56), "chip", 9, 2.6, Color(0.75, 0.73, 0.69, 0.55), 0, "hole", 0.13],
	"tile": [Color(0.92, 0.92, 0.9), "shard", 8, 2.8, Color(0.9, 0.9, 0.88, 0.4), 0, "hole", 0.13],
	"wood": [Color(0.62, 0.43, 0.24), "splinter", 10, 2.9, Color(0.66, 0.52, 0.36, 0.3), 0, "hole_wood", 0.13],
	"metal": [Color(0.6, 0.62, 0.66), "chip", 2, 3.0, Color(0.7, 0.7, 0.7, 0.15), 12, "hole_metal", 0.1],
	"grass": [Color(0.34, 0.27, 0.16), "chip", 12, 2.4, Color(0.42, 0.34, 0.22, 0.45), 0, "", 0.0],
	"carpet": [Color(0.6, 0.57, 0.54), "fluff", 7, 1.4, Color(0.62, 0.6, 0.57, 0.3), 0, "", 0.0],
	"glass": [Color(0.82, 0.92, 1.0), "shard", 12, 3.0, Color(0.9, 0.95, 1.0, 0.1), 0, "web", 0.34],
	"water": [Color(0.75, 0.88, 0.95), "drop", 16, 3.4, Color(0.85, 0.92, 0.96, 0.35), 0, "", 0.0],
	"prop": [Color(0.85, 0.82, 0.75), "chip", 8, 2.0, Color(0.8, 0.78, 0.74, 0.3), 0, "", 0.0],
}

static var _holes: Array[Node] = []
static var _hole_tex := {}
static var _cases := {} # false = cartridge case, true = shotgun shell


const RAY_SPEED := 85.0 # m/s: how fast the ray gun's light is seen to fly (what it does is decided at once)


## The ray gun's shot: a glowing bolt with rings round it that flies to where it hits. (1.33.0) The wonder weapons' own:
## the Stormcaller's lightning is there at once, the Cryo-Blaster's beam of frost, the Tidebreaker's slug of sea water.
static func ray(parent: Node, from: Vector3, to: Vector3, color: Color, gun := Arsenal.RAYGUN) -> void:
	if Fx.off():
		return
	var long := from.distance_to(to)
	if long < 0.5:
		return
	if gun == Arsenal.COIL:
		bolt(parent, PackedVector3Array([from, to]), color, 0.16)
		return
	if gun == Arsenal.CRYO:
		_beam(parent, from, to, color)
		return
	var way := (to - from) / long
	var root := Node3D.new()
	parent.add_child(root)
	root.global_transform = Transform3D(Basis.looking_at(way, Vector3.RIGHT if absf(way.y) > 0.99 else Vector3.UP), from)
	var fat := 2.2 if gun == Arsenal.TIDE else 1.0
	for part: Array in [["core", 0.030 * fat, 0.46 * fat, color.lerp(Color.WHITE, 0.72), 5.0], ["glow", 0.085 * fat, 0.70 * fat, color, 1.6]]:
		var mi := MeshInstance3D.new()
		var c := CapsuleMesh.new()
		c.radius = part[1]
		c.height = part[2]
		c.radial_segments = 16
		c.rings = 4
		mi.mesh = c
		mi.rotation.x = PI * 0.5
		mi.material_override = _light_stuff(part[3], part[4], part[0] == "glow")
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(mi)
	if gun == Arsenal.TIDE: # spray all the way
		Fx.emit(parent, from + way * 0.3, Fx.bit_mesh("drop"), {"amount": 26, "life": 0.5, "dir": way, "spread": 14.0, "vel": Vector2(8.0, 18.0),
			"grav": Vector3(0, -9.0, 0), "ramp": [Color(0.75, 0.95, 1.0), Color(0.3, 0.75, 0.8, 0.0)]})
	for i in 3 if gun != Arsenal.TIDE else 0:
		var ring := MeshInstance3D.new()
		var t := TorusMesh.new()
		t.inner_radius = 0.075 + i * 0.022
		t.outer_radius = t.inner_radius + 0.014
		t.rings = 24
		t.ring_segments = 8
		ring.mesh = t
		ring.rotation.x = PI * 0.5
		ring.position.z = 0.10 + i * 0.15
		ring.material_override = _light_stuff(color, 2.4 - i * 0.6, true)
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(ring)
	var l := OmniLight3D.new()
	l.light_color = color
	l.light_energy = 2.6
	l.omni_range = 4.5
	root.add_child(l)
	var tw := root.create_tween()
	tw.tween_property(root, "global_position", to, long / RAY_SPEED)
	tw.tween_callback(root.queue_free)


## ...and what it does there, after `wait` s.
static func ray_burst(parent: Node, at: Vector3, normal: Vector3, color: Color, wait: float, gun := Arsenal.RAYGUN) -> void:
	var go := func() -> void:
		Sfx.play_at(parent, {Arsenal.COIL: "coil_hit", Arsenal.CRYO: "frost_hit", Arsenal.TIDE: "tide_hit"}.get(gun, "ray_hit"), at, -2.0, 14.0)
		if Fx.off():
			return
		var p := at + normal * 0.08
		if gun == Arsenal.CRYO: # ice flies off, a puff of cold
			Fx.light(parent, p + normal * 0.25, color, 4.0, 5.0, 0.25)
			Fx.emit(parent, p, Fx.bit_mesh("shard"), {"amount": 14, "life": 0.7, "dir": normal, "spread": 70.0, "vel": Vector2(1.5, 5.0), "grav": Vector3(0, -9.0, 0),
				"ramp": [Color(0.9, 0.98, 1.0), Color(0.6, 0.85, 1.0, 0.0)]})
			Fx.emit(parent, p, Fx.quad("smoke"), {"amount": 5, "life": 0.9, "dir": normal, "spread": 60.0, "vel": Vector2(0.3, 1.2), "damp": 2.0, "scale": Vector2(0.3, 0.6),
				"grow": Vector2(0.6, 1.6), "exact": true, "ramp": [Color(0.85, 0.95, 1.0, 0.5), Color(0.8, 0.9, 1.0, 0.0)]})
			return
		if gun == Arsenal.TIDE: # a splash
			Fx.ring(parent, p, Color(0.6, 0.95, 1.0, 0.8), 2.2, 0.4, 0.2)
			Fx.emit(parent, p, Fx.bit_mesh("drop"), {"amount": 40, "life": 0.8, "dir": normal, "spread": 85.0, "vel": Vector2(2.0, 7.0), "grav": Vector3(0, -9.8, 0),
				"ramp": [Color(0.8, 0.97, 1.0), Color(0.35, 0.8, 0.85, 0.0)]})
			Fx.emit(parent, p, Fx.quad("smoke"), {"amount": 8, "life": 0.8, "dir": normal, "spread": 75.0, "vel": Vector2(0.8, 3.0), "damp": 2.4, "grav": Vector3(0, -1.0, 0),
				"scale": Vector2(0.4, 0.8), "grow": Vector2(0.6, 1.8), "exact": true, "ramp": [Color(0.85, 0.97, 1.0, 0.6), Color(0.6, 0.9, 0.95, 0.0)]})
			return
		Fx.light(parent, p + normal * 0.25, color, 7.0, 7.0, 0.32)
		Fx.ring(parent, p, Color(color, 0.85), 1.5, 0.34, 0.16)
		Fx.emit(parent, p, Fx.bit_mesh("spark"), {"amount": 22, "life": 0.45, "dir": normal, "spread": 80.0, "vel": Vector2(2.0, 8.0), "align": true,
			"ramp": [color.lerp(Color.WHITE, 0.7) * 2.0, color * 1.6, Color(color, 0.0)]})
		Fx.emit(parent, p, Fx.quad("smoke"), {"amount": 7, "life": 0.7, "dir": normal, "spread": 70.0, "vel": Vector2(0.4, 2.0), "damp": 2.2, "grav": Vector3(0, 0.6, 0),
			"scale": Vector2(0.35, 0.75), "grow": Vector2(0.5, 1.8), "exact": true, "ramp": [Color(color, 0.55), Color(color.darkened(0.35), 0.30), Color(color.darkened(0.5), 0.0)]})
	if wait < 0.02:
		go.call()
	else:
		parent.get_tree().create_timer(wait).timeout.connect(go)


## (1.33.0) Lightning along `path` (one bolt from point to point, with a fork or two), there for `life` s.
static func bolt(parent: Node, path: PackedVector3Array, color: Color, life := 0.14) -> void:
	if Fx.off() or path.size() < 2:
		return
	var mi := MeshInstance3D.new()
	var im := ImmediateMesh.new()
	im.surface_begin(Mesh.PRIMITIVE_LINES)
	for k in path.size() - 1:
		var a := path[k]
		var b := path[k + 1]
		var n := clampi(int(a.distance_to(b) / 0.35), 4, 40)
		var last := a
		for s in range(1, n + 1):
			var j := 0.0 if s == n else 0.22
			var nxt := a.lerp(b, float(s) / n) + Vector3(randf_range(-j, j), randf_range(-j, j), randf_range(-j, j))
			im.surface_add_vertex(last)
			im.surface_add_vertex(nxt)
			if randf() < 0.12: # a fork that dies out
				var f := nxt
				for q in 3:
					var g := f + Vector3(randf_range(-0.3, 0.3), randf_range(-0.3, 0.2), randf_range(-0.3, 0.3))
					im.surface_add_vertex(f)
					im.surface_add_vertex(g)
					f = g
			last = nxt
	im.surface_end()
	mi.mesh = im
	mi.material_override = _light_stuff(color.lerp(Color.WHITE, 0.5), 3.0, true)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	for k in path.size():
		if k > 0 or path.size() == 2:
			Fx.light(parent, path[k], color, 3.0, 4.0, life + 0.1)
	parent.get_tree().create_timer(life).timeout.connect(mi.queue_free)


## (1.33.0) The Cryo-Blaster's beam: a pale stream that thins out, frost motes along it.
static func _beam(parent: Node, from: Vector3, to: Vector3, color: Color) -> void:
	var long := from.distance_to(to)
	var mi := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = 0.018
	c.bottom_radius = 0.05
	c.height = long
	c.radial_segments = 10
	c.rings = 1
	mi.mesh = c
	mi.material_override = _light_stuff(color, 1.8, true)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	var way := (to - from) / long
	mi.global_transform = Transform3D(Basis.looking_at(way, Vector3.RIGHT if absf(way.y) > 0.99 else Vector3.UP) * Basis(Vector3.RIGHT, PI * 0.5), (from + to) * 0.5)
	for k: float in [0.25, 0.5, 0.75]:
		Fx.emit(parent, from.lerp(to, k), Fx.quad("smoke"), {"amount": 2, "life": 0.6, "vel": Vector2(0.1, 0.4), "scale": Vector2(0.08, 0.16),
			"grow": Vector2(0.4, 1.0), "exact": true, "ramp": [Color(0.85, 0.97, 1.0, 0.45), Color(0.8, 0.95, 1.0, 0.0)]})
	var tw := mi.create_tween()
	tw.tween_property(mi, "scale", Vector3(0.2, 1.0, 0.2), 0.09)
	tw.tween_callback(mi.queue_free)


## (1.33.0) The Tidebreaker's whirlpool: a ball of sea water spinning where it landed, a ring of spray turning round it and drawing in.
static func vortex(parent: Node, at: Vector3, life: float, reach: float, better: bool) -> void:
	if _headless():
		return
	var root := Node3D.new()
	parent.add_child(root)
	root.global_position = at
	var tint := Color(0.25, 1.0, 0.82) if not better else Color(0.2, 0.7, 1.0)
	var orb := MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radius = 0.32
	ball.height = 0.64
	ball.radial_segments = 20
	ball.rings = 10
	orb.mesh = ball
	orb.material_override = _light_stuff(tint, 1.6, true)
	orb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(orb)
	var spin := Node3D.new()
	root.add_child(spin)
	for k in 3: # three rings of spray, tilted a little, each turning
		var ring := MeshInstance3D.new()
		var t := TorusMesh.new()
		t.inner_radius = 0.88
		t.outer_radius = 1.0
		t.rings = 32
		t.ring_segments = 6
		ring.mesh = t
		ring.material_override = _light_stuff(tint.lerp(Color(0.85, 0.97, 1.0), 0.4), 0.9 - k * 0.2, true)
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ring.scale = Vector3.ONE * reach * (1.0 - k * 0.25)
		ring.rotation = Vector3(0.15 * (k - 1), k * 1.1, 0.1 * k)
		ring.position.y = -0.5 + k * 0.25
		spin.add_child(ring)
	var tw := root.create_tween().set_parallel(true)
	tw.tween_property(spin, "rotation:y", -TAU * life * 1.8, life)
	tw.tween_property(spin, "scale", Vector3(0.25, 0.6, 0.25), life).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(orb, "scale", Vector3.ONE * 1.9, life).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(root.queue_free)
	if Fx.off():
		return
	var steps := maxi(roundi(life / 0.25), 2)
	for i in steps: # spray thrown off the rim, falling inward
		var mist := root.create_tween()
		mist.tween_interval(i * life / steps)
		mist.tween_callback(func() -> void:
			if is_instance_valid(root):
				Fx.emit(parent, at + Vector3.DOWN * 0.5, Fx.bit_mesh("drop"), {"amount": 14, "life": 0.5, "dir": Vector3.UP, "spread": 70.0, "vel": Vector2(1.0, 3.5),
					"radius": reach * (1.0 - 0.6 * float(i) / steps), "grav": Vector3(0, -6.0, 0), "ramp": [Color(0.8, 0.97, 1.0), Color(0.35, 0.8, 0.85, 0.0)]}))


static var _lights := {}


static func _light_stuff(color: Color, strength: float, soft: bool) -> StandardMaterial3D:
	var key := [color, strength, soft]
	if not _lights.has(key):
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = Color(color.r * strength, color.g * strength, color.b * strength, 0.5 if soft else 1.0)
		m.disable_fog = true
		if soft:
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		_lights[key] = m
	return _lights[key]


static func _headless() -> bool:
	return DisplayServer.get_name() == "headless"


## Bits of the surface, dust, sparks on metal, a mark that fades after a while, and the impact sound.
## `group` is a surface group, or "prop:<id>" for a fake prop (bits of what that prop is made of).
static func impact(parent: Node, pos: Vector3, normal: Vector3, group: String, sound := true) -> void:
	var prop := -1
	if group.begins_with("prop:"):
		prop = int(group.substr(5))
		group = "prop"
	if sound:
		Sfx.play_at(parent, "impact_" + group, pos, -7.0, 5.0)
	if _headless():
		return
	var at := pos + normal * 0.03
	if prop >= 0 and prop < PropLibrary.count():
		Fx.prop_bits(parent, at, -normal, prop, 8)
		return
	var spec: Array = IMPACTS.get(group, IMPACTS["concrete"])
	var col: Color = spec[0]
	var soft := group == "carpet"
	Fx.emit(parent, at, Fx.bit_mesh(spec[1]), {"amount": spec[2], "life": 0.6, "dir": (normal + Vector3.UP * 0.25).normalized(),
		"spread": 42.0 if group == "water" else 55.0, "vel": Vector2(float(spec[3]) * 0.4, float(spec[3])),
		"grav": Vector3(0, -2.0 if soft else -9.0, 0), "damp": 2.0 if soft else 0.0, "spin": 500.0,
		"scale": Vector2(0.35, 0.85), "align": group == "water", "ramp": [col, col * 0.92, col * 0.85]})
	var dust: Color = spec[4]
	Fx.emit(parent, at, Fx.quad("smoke"), {"amount": 4, "life": 0.7, "dir": normal, "spread": 30.0, "vel": Vector2(0.3, 1.3),
		"damp": 2.5, "grav": Vector3(0, 0.15, 0), "scale": Vector2(0.12, 0.28), "grow": Vector2(0.5, 1.8),
		"ramp": [Color(dust, dust.a), Color(dust, dust.a * 0.5), Color(dust, 0.0)]})
	if int(spec[5]) > 0:
		Fx.emit(parent, at, Fx.bit_mesh("spark"), {"amount": spec[5], "life": 0.32, "dir": normal, "spread": 48.0,
			"vel": Vector2(2.5, 7.0), "grav": Vector3(0, -9, 0), "align": true,
			"ramp": [Color(1.0, 0.95, 0.75), Color(1.0, 0.65, 0.2), Color(1.0, 0.35, 0.05, 0.0)]})
	if group == "water":
		Fx.ring(parent, pos + Vector3.UP * 0.02, Color(0.8, 0.92, 1.0, 0.5), 0.5, 0.7, 0.16)
	if spec[6] != "":
		_hole(parent, pos, normal, group, str(spec[6]), float(spec[7]))


static func _hole(parent: Node, pos: Vector3, normal: Vector3, group: String, which: String, size: float) -> void:
	var d := Decal.new()
	d.texture_albedo = Fx.tex("web") if which == "web" else _hole_texture(which)
	d.size = Vector3(size, 0.08, size) * randf_range(0.85, 1.2)
	if group == "metal":
		d.modulate = Color(0.9, 0.9, 0.95)
	d.upper_fade = 0.2
	d.lower_fade = 0.2
	d.cull_mask = MapLight.DECALS_ON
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


## Soft grey puffs rising from the muzzle.
static func smoke(parent: Node, at: Vector3, puffs: int, color := Color(0.78, 0.78, 0.76, 0.2)) -> void:
	Fx.smoke(parent, at, puffs, 0.17, color, 0.9, 0.45, 0.5)


## One spent case (or shotgun shell): flies out sideways, bounces on the floor and lies there a while.
static func casing(parent: Node, at: Vector3, vel: Vector3, color: Color, shell := false, big := 1.0, carried := Vector3.ZERO) -> void:
	if _headless():
		return
	var mi := MeshInstance3D.new()
	mi.mesh = _case_mesh(shell, color)
	mi.scale = Vector3.ONE * 1.25 * big
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var basis := Basis(Vector3.RIGHT, PI * 0.5) * Basis(Vector3.UP, randf() * TAU)
	var v := vel * randf_range(1.6, 2.2) + Vector3(randf_range(-0.3, 0.3), randf_range(0, 0.4), randf_range(-0.3, 0.3)) + carried
	FxBits.of(parent).add(mi, Transform3D(basis, at), v, randf_range(3.5, 4.5), 0.01, 0.42, 22.0)


## An empty case, turned on a lathe: rim, groove, body, shoulder and open neck; or a fired shell, red over brass.
static func _case_mesh(shell: bool, color: Color) -> Mesh:
	if _cases.has(shell):
		return _cases[shell]
	var brass := Color(0.83, 0.62, 0.27)
	var parts: Array = [] # [colour, finish, points (radius, height) in mm from the base up]
	if shell:
		parts = [[brass, "metal", [[0, 0.4], [3.2, 0.4], [3.2, 0], [11.1, 0], [11.1, 1.8], [10.2, 2.2], [10.2, 14], [10.0, 14.4]]],
			[color, "painted", [[10.05, 14.2], [10.1, 15], [10.1, 56], [9.6, 60], [8.9, 60.5], [8.8, 58], [9.2, 40], [0, 39]]]]
	else:
		parts = [[brass, "metal", [[0, 0.3], [2.6, 0.3], [2.6, 0], [5.6, 0], [5.6, 1.4], [4.8, 1.8], [4.8, 2.8], [5.7, 3.8], [5.1, 30], [4.3, 33.5], [4.3, 38.7], [3.9, 38.7], [3.9, 33], [0, 31]]]]
	var mesh := ArrayMesh.new()
	for part: Array in parts:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var pts: Array = part[2]
		var n := 14
		for i in pts.size() - 1:
			var a := Vector2(pts[i][0], pts[i][1]) * 0.001
			var b := Vector2(pts[i + 1][0], pts[i + 1][1]) * 0.001
			var out := Vector2((b - a).y, -(b - a).x).normalized()
			for j in n:
				var q: Array = []
				for c: Array in [[a, j], [b, j], [b, j + 1], [a, j + 1]]:
					var t := float(c[1]) / n * TAU
					q.append([Vector3(c[0].x * cos(t), c[0].y - (0.030 if shell else 0.0195), c[0].x * sin(t)), Vector3(out.x * cos(t), out.y, out.x * sin(t))])
				for k: int in [0, 1, 2, 0, 2, 3]:
					st.set_normal(q[k][1])
					st.add_vertex(q[k][0])
		st.set_material(PropLibrary.color_material(part[0], false, part[1]))
		st.commit(mesh)
	_cases[shell] = mesh
	return mesh


## Bullet marks, generated once: "hole" (plaster crater with a light chipped rim), "hole_wood" (a split
## along the grain), "hole_metal" (a dent with a bright edge).
static func _hole_texture(which := "hole") -> Texture2D:
	if _hole_tex.has(which):
		return _hole_tex[which]
	var n := 64
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	var noise := FastNoiseLite.new()
	noise.seed = 7
	noise.frequency = 0.18
	for y in n:
		for x in n:
			var v := Vector2(x - n * 0.5 + 0.5, y - n * 0.5 + 0.5) / (n * 0.5)
			var k := noise.get_noise_2d(x, y)
			if which == "hole_wood":
				v.x *= 1.9
				k *= 1.6
			var r := v.length() + k * 0.14
			var c := Color(0, 0, 0, 0)
			if r < 0.26:
				c = Color(0.04, 0.035, 0.03, 1.0)
			elif which == "hole_metal":
				if r < 0.42:
					c = Color(0.85, 0.86, 0.9, 0.95)
				elif r < 0.7:
					c = Color(0.15, 0.15, 0.17, (0.7 - r) / 0.28 * 0.6)
			elif r < 0.52:
				var rim := Color(0.78, 0.62, 0.42) if which == "hole_wood" else Color(0.86, 0.84, 0.8)
				c = Color(rim * (0.75 + k * 0.5), clampf((0.52 - r) / 0.1, 0.0, 1.0) * 0.95)
			elif r < 0.85:
				c = Color(0.2, 0.18, 0.16, (0.85 - r) / 0.33 * 0.3)
			img.set_pixel(x, y, c)
	img.generate_mipmaps()
	_hole_tex[which] = ImageTexture.create_from_image(img)
	return _hole_tex[which]
