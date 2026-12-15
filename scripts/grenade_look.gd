class_name GrenadeLook
extends Node3D
## What a thrown grenade looks like (1.23.0). The body itself (game.gd) starts in front of the thrower's eyes
## the moment the server says so; its flight, bounces and fuse are not touched here. On screen the grenade
## stays in the throwing hand until the hand lets go, then joins the real flight within a blink.

const HAND := 1.0 # the model is made hand-sized...
const FLYING := 2.1 # ...and grows on the way out, so a prop across the room still sees it coming
const JOIN := 0.2

var thrower: Node
var drop := 0.0 # the body is a bigger ball than the picture: keep the picture on the floor
var _shown := false
var _t := 0.0
var _life := 0.0
var _from := Vector3.ZERO
var _lamp: MeshInstance3D


static func make(by: Node, radius: float) -> GrenadeLook:
	var l := GrenadeLook.new()
	l.name = "Look"
	l.thrower = by
	l.drop = radius - 0.041 * FLYING
	l.top_level = true
	l.visible = false
	var m := make_model()
	l.add_child(m)
	l._lamp = m.get_node("Lamp")
	if not Fx.off():
		l.add_child(_trail())
	return l


## A thin thread of fuse smoke, so the eye can follow it through the air.
static func _trail() -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.add_to_group("drifts")
	p.amount = 26
	p.lifetime = 0.55
	p.local_coords = false
	p.gravity = Vector3(0, 0.35, 0)
	p.spread = 180.0
	p.initial_velocity_min = 0.02
	p.initial_velocity_max = 0.12
	p.scale_amount_min = 0.7
	p.scale_amount_max = 1.3
	var grow := Curve.new()
	grow.add_point(Vector2(0, 0.35))
	grow.add_point(Vector2(1, 1))
	p.scale_amount_curve = grow
	var fade := Gradient.new()
	fade.set_color(0, Color(0.93, 0.92, 0.88, 0.5))
	fade.set_color(1, Color(0.9, 0.9, 0.88, 0.0))
	p.color_ramp = fade
	var q := QuadMesh.new()
	q.size = Vector2(0.09, 0.09)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	var g := GradientTexture2D.new()
	g.fill = GradientTexture2D.FILL_RADIAL
	g.fill_from = Vector2(0.5, 0.5)
	g.fill_to = Vector2(0.5, 0.0)
	g.gradient = Gradient.new()
	g.gradient.set_color(0, Color.WHITE)
	g.gradient.set_color(1, Color(1, 1, 1, 0))
	m.albedo_texture = g
	q.material = m
	p.mesh = q
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return p


## A round fragmentation grenade, 8 cm across: ribbed shell, fuse, lever, pin ring and an arming light.
static func make_model() -> Node3D:
	var root := Node3D.new()
	root.name = "Grenade"
	var olive := PropLibrary.color_material(Color(0.2, 0.26, 0.13), false, "painted")
	var dark := PropLibrary.color_material(Color(0.1, 0.13, 0.07), false, "painted")
	var steel := Weapons.material("steel")
	_part(root, "sphere", Vector3(0.078, 0.084, 0.078), Vector3.ZERO, Vector3.ZERO, olive)
	for y: float in [-0.02, 0.0, 0.02]: # ribs
		var r := sqrt(1.0 - pow(y / 0.042, 2.0)) * 0.0815
		_part(root, "cyl", Vector3(r, 0.0045, r), Vector3(0, y, 0), Vector3.ZERO, dark)
	_part(root, "cyl", Vector3(0.0835, 0.006, 0.0835), Vector3(0, 0.0095, 0), Vector3.ZERO, PropLibrary.color_material(Color(0.86, 0.68, 0.12), false, "painted"))
	_part(root, "cyl", Vector3(0.034, 0.016, 0.034), Vector3(0, 0.045, 0), Vector3.ZERO, steel)
	_part(root, "cyl", Vector3(0.022, 0.016, 0.022), Vector3(0, 0.058, 0), Vector3.ZERO, steel)
	_part(root, "box", Vector3(0.013, 0.004, 0.034), Vector3(0, 0.066, 0.011), Vector3(8, 0, 0), steel) # the lever
	_part(root, "box", Vector3(0.013, 0.062, 0.004), Vector3(0, 0.034, 0.037), Vector3(-18, 0, 0), steel)
	var ring := MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = 0.0095
	t.outer_radius = 0.0125
	t.rings = 16
	t.ring_segments = 6
	ring.mesh = t
	ring.material_override = steel
	ring.position = Vector3(-0.023, 0.052, 0)
	ring.rotation_degrees = Vector3(0, 0, 72)
	root.add_child(ring)
	var lamp := _part(root, "sphere", Vector3(0.012, 0.012, 0.012), Vector3(0, 0.067, -0.004), Vector3.ZERO, null)
	lamp.name = "Lamp"
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = Color(1.0, 0.16, 0.08)
	lamp.material_override = glow
	return root


## A smoke grenade (kind 1, grey can) or a flashbang (kind 2, black with a white band) instead of the olive frag (1.32.0).
static func tint(look: Node, kind: int) -> void:
	if look == null:
		return
	var body := PropLibrary.color_material(Color(0.55, 0.57, 0.55) if kind == 1 else Color(0.1, 0.1, 0.11), false, "painted")
	var band := PropLibrary.color_material(Color(0.25, 0.27, 0.25) if kind == 1 else Color(0.92, 0.92, 0.88), false, "painted")
	var n := 0
	for m in look.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		if mi.name == "Lamp":
			continue
		if n == 0:
			mi.material_override = body
		elif n <= 4:
			mi.material_override = band
		n += 1


static func _part(root: Node3D, shape: String, size: Vector3, at: Vector3, turn: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = PropLibrary.part_mesh(shape, size)
	mi.material_override = mat
	mi.position = at
	mi.rotation_degrees = turn
	root.add_child(mi)
	return mi


func _process(delta: float) -> void:
	var b := get_parent() as Node3D
	_life += delta
	var here := b.global_position + Vector3.DOWN * drop
	if not _shown:
		if thrower and is_instance_valid(thrower) and thrower.alive and _life < HunterBody.THROW_TIME:
			if thrower.held_grenade() != null:
				return
			_from = thrower.throwing_hand()
		else:
			_from = here
		_shown = true
		visible = true
	_t += delta
	var k := smoothstep(0.0, 1.0, minf(_t / JOIN, 1.0))
	global_transform = Transform3D(b.global_basis.orthonormalized().scaled(Vector3.ONE * lerpf(HAND, FLYING, k)), _from.lerp(here, k))
	# The light blinks faster as the fuse burns down.
	_lamp.visible = fposmod(_life * _life * 3.2 + _life * 2.0, 1.0) < 0.5
