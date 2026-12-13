class_name Mirrors
extends Node
## Mirrors that show the room (1.27.0). On Medium and High the nearest one in view is real: a second camera looks
## out of it from where the eye would be behind the glass, with the glass as its near plane, so the picture fits the
## pane exactly. Panes in one row on the same wall share that picture. All the others, and all of them on Low, show
## a plain made-up room that moves as you walk past.
##
## Nothing here tells a real prop from a fake: every Floor Mirror gets its pane from PropLibrary, and who is
## nearest is decided by distance alone.

const SELF := 1 << 12 # our own body in first person: only the mirror's camera draws this layer
const FAR := 38.0 # how deep the room in the glass is
const REACH := 13.0 # m
const ROW := 4.5 # panes this far apart on one wall still share a picture
const STEPS := [128, 192, 256, 384, 512, 768, 1024] # heights of the picture

const SHADER := """
shader_type spatial;
render_mode diffuse_burley;
uniform sampler2D picture : filter_linear, repeat_disable, hint_default_black;
uniform float live = 0.0;
uniform vec3 middle;
uniform vec3 across = vec3(1.0, 0.0, 0.0); // 1 / the width of the picture long
uniform vec3 upward = vec3(0.0, 1.0, 0.0);
varying vec3 at;
void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 r = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).xyz;
	float h = r.y / max(0.2, length(r.xz));
	float turn = abs(fract(atan(r.x, r.z) * 0.9549 + 0.2) - 0.5);
	vec3 wall = vec3(0.60, 0.62, 0.61) * (0.9 + 0.2 * turn);
	wall = mix(wall, vec3(0.2, 0.22, 0.24), smoothstep(0.375, 0.39, turn) * smoothstep(0.31, 0.29, h));
	vec3 c = mix(vec3(0.30, 0.29, 0.28), wall, smoothstep(-0.44, -0.40, h));
	c = mix(c, vec3(0.84, 0.84, 0.82), smoothstep(0.50, 0.54, h));
	vec3 d = at - middle;
	vec3 seen = textureLod(picture, vec2(0.5 + dot(d, across), 0.5 - dot(d, upward)), 0.0).rgb;
	ALBEDO = c * vec3(0.92, 0.99, 1.0) * (1.0 - live);
	EMISSION = seen * vec3(0.90, 0.94, 0.93) * live;
	ROUGHNESS = mix(0.06, 0.9, live);
	SPECULAR = 0.8 * (1.0 - live);
	METALLIC = 0.25 * (1.0 - live);
}
"""

var game: Node
var _vp: SubViewport
var _cam: Camera3D
var _main: Array = [] # the panes that show the picture now
var _rect := Rect2() # what the picture covers on the glass, measured from the first pane's middle
var _next := 0.0
var _world: WorldEnvironment
var _shown: Node = null # the player whose own body is in the mirror


## A pane of `size`, facing the +Z of the node it is put on.
static func pane(size: Vector2) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = "MirrorGlass"
	var q := QuadMesh.new()
	q.size = size
	mi.mesh = q
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if DisplayServer.get_name() != "headless":
		var m := ShaderMaterial.new()
		m.resource_name = "mat_glass"
		m.shader = Fx.shader("mirror", SHADER)
		mi.material_override = m
	mi.add_to_group("mirror")
	return mi


func _ready() -> void:
	process_priority = 900 # after the cameras
	_vp = SubViewport.new()
	_vp.name = "Picture"
	_vp.size = Vector2i(256, 256)
	_vp.use_hdr_2d = true # (the real picture does the tone mapping, once)
	_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_vp.positional_shadow_atlas_size = 1024
	_vp.mesh_lod_threshold = 3.0
	_vp.msaa_3d = Viewport.MSAA_2X
	_vp.gui_disable_input = true
	add_child(_vp)
	_cam = Camera3D.new()
	_cam.cull_mask = 0xFFFFF & ~ViewGun.LAYER
	_vp.add_child(_cam)


func _process(delta: float) -> void:
	var eye := get_viewport().get_camera_3d()
	var on: bool = eye != null and MapBuilder._gfx_quality() >= 1 and not OS.get_cmdline_user_args().has("--no-mirrors")
	if on:
		_next -= delta
		if _next <= 0.0 or not _main.is_empty() and not _in_view(eye, _main[0]):
			_next = 0.15
			_choose(eye)
	elif not _main.is_empty():
		_turn_off()
	if not _main.is_empty() and not is_instance_valid(_main[0]):
		_turn_off()
	if not _main.is_empty():
		_aim(eye)
	for g in _fading.keys(): # the made-up room gives way to the real one, and back
		if not is_instance_valid(g):
			_fading.erase(g)
			continue
		var to := 1.0 if _main.has(g) else 0.0
		_fading[g] = move_toward(_fading[g], to, delta * (8.0 if to > 0.0 else 20.0))
		(g.material_override as ShaderMaterial).set_shader_parameter("live", smoothstep(0.0, 1.0, _fading[g]))
		if to == 0.0 and _fading[g] <= 0.0:
			_fading.erase(g)


var _fading := {} # pane -> how real it is now


func _in_view(eye: Camera3D, g: Variant) -> bool:
	if not is_instance_valid(g) or not (g as Node3D).is_visible_in_tree():
		return false
	var m: MeshInstance3D = g
	if m.get_world_3d() != eye.get_world_3d(): # (the little stages of the wheel and the locker)
		return false
	var t := m.global_transform
	var to := eye.global_position - t.origin
	if to.length() > REACH or to.dot(t.basis.z.normalized()) < 0.04:
		return false
	var s := (m.mesh as QuadMesh).size * 0.5
	for c: Vector2 in [Vector2.ZERO, Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		if eye.is_position_in_frustum(t * Vector3(c.x * s.x, c.y * s.y, 0)):
			return true
	return false


func _choose(eye: Camera3D) -> void:
	var near: Array = []
	for g in get_tree().get_nodes_in_group("mirror"):
		if _in_view(eye, g):
			near.append(g)
	var from := eye.global_position
	near.sort_custom(func(a: Node3D, b: Node3D) -> bool:
		return a.global_position.distance_squared_to(from) < b.global_position.distance_squared_to(from))
	var first: MeshInstance3D = null
	for g: MeshInstance3D in near.slice(0, 8):
		if _seen(from, g):
			first = g
			break
	if first == null:
		_turn_off()
		return
	var n := first.global_basis.z.normalized()
	var up := first.global_basis.y.normalized()
	_main = [first]
	for g in get_tree().get_nodes_in_group("mirror"):
		if g == first or not (g as Node3D).is_visible_in_tree() or (g as Node3D).get_world_3d() != first.get_world_3d():
			continue
		var t: Transform3D = (g as Node3D).global_transform
		var d := t.origin - first.global_position
		if t.basis.z.normalized().dot(n) > 0.9995 and absf(d.dot(n)) < 0.012 and t.basis.y.normalized().dot(up) > 0.9995 and d.length() < ROW:
			_main.append(g)
	for g in _main:
		if not _fading.has(g):
			_fading[g] = 0.0
		(g.material_override as ShaderMaterial).set_shader_parameter("picture", _vp.get_texture())


## Nothing between the eye and the pane (its middle or one of its sides)?
func _seen(from: Vector3, g: MeshInstance3D) -> bool:
	var t := g.global_transform
	var s := (g.mesh as QuadMesh).size * 0.4
	var q := PhysicsRayQueryParameters3D.new()
	q.from = from
	q.collision_mask = PH.LAYER_WORLD
	var own: Node = g # (the pane of a Floor Mirror stands in that prop's own box)
	while own != null and not (own is CollisionObject3D):
		own = own.get_parent()
	if own != null:
		q.exclude = [(own as CollisionObject3D).get_rid()]
	var space := g.get_world_3d().direct_space_state
	for c: Vector2 in [Vector2.ZERO, Vector2(-s.x, s.y), Vector2(s.x, s.y), Vector2(-s.x, -s.y), Vector2(s.x, -s.y)]:
		q.to = t * Vector3(c.x, c.y, 0.06)
		if space.intersect_ray(q).is_empty():
			return true
	return false


func _aim(eye: Camera3D) -> void:
	var first: MeshInstance3D = _main[0]
	var t := first.global_transform
	var n := t.basis.z.normalized()
	var up := t.basis.y.normalized()
	var side := up.cross(-n) # to the right in the picture
	var box := Rect2()
	for g in _main:
		if not is_instance_valid(g):
			continue
		var d: Vector3 = (g as Node3D).global_position - t.origin
		var s: Vector2 = (g.mesh as QuadMesh).size * Vector2((g as Node3D).global_basis.x.length(), (g as Node3D).global_basis.y.length())
		var r := Rect2(Vector2(d.dot(side), d.dot(up)) - s * 0.5, s)
		box = r if g == first else box.merge(r)
	var from := eye.global_position
	var off := (from - t.origin).dot(n)
	if off < 0.02:
		return
	var mid := t.origin + side * box.get_center().x + up * box.get_center().y
	var behind := from - n * 2.0 * off
	var near := off + 0.004
	var k := near / off
	_cam.global_transform = Transform3D(Basis(side, up, -n), behind)
	var to := mid - behind
	_cam.keep_aspect = Camera3D.KEEP_HEIGHT
	_cam.set_frustum(box.size.y * k, Vector2(to.dot(side), to.dot(up)) * k, near, off + FAR)
	# As sharp as it is big on the screen.
	var tall := float(get_viewport().get_visible_rect().size.y) * box.size.y / (2.0 * maxf(from.distance_to(mid), 0.3) * tan(deg_to_rad(eye.fov) * 0.5))
	var most := 1024 if MapBuilder._gfx_quality() >= 2 else 512
	var want := int(STEPS[0])
	for s: int in STEPS:
		if s <= most and float(want) < tall * (1.0 if s > _vp.size.y else 0.8):
			want = s
	var wide := clampi(roundi(want * box.size.x / box.size.y / 8.0) * 8, 64, 2048)
	if _vp.size != Vector2i(wide, want):
		_vp.size = Vector2i(wide, want)
	_vp.use_occlusion_culling = get_viewport().use_occlusion_culling
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_light_like_the_room()
	for g in _main:
		if is_instance_valid(g):
			var m: ShaderMaterial = g.material_override
			m.set_shader_parameter("middle", mid)
			m.set_shader_parameter("across", side / box.size.x)
			m.set_shader_parameter("upward", up / box.size.y)
	var me: Node = game.local_player() if game != null else null
	if me != _shown and is_instance_valid(_shown):
		_shown.show_in_mirror(false)
	_shown = me
	if me != null:
		me.show_in_mirror(me.camera == eye)


## The same sky and light as the view has, without what works on the finished picture.
func _light_like_the_room() -> void:
	if is_instance_valid(_world) and _world.is_inside_tree() and _cam.environment != null and _cam.get_meta("of", null) == _world.environment:
		return
	_world = null
	for n in get_tree().root.find_children("*", "WorldEnvironment", true, false):
		if not (n.get_viewport() is SubViewport):
			_world = n
	if _world == null or _world.environment == null:
		return
	var e: Environment = _world.environment.duplicate()
	e.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	e.tonemap_exposure = 1.0
	e.tonemap_white = 1.0
	e.adjustment_enabled = false
	e.glow_enabled = false
	e.ssao_enabled = false
	e.ssil_enabled = false
	e.ssr_enabled = false
	_cam.environment = e
	_cam.set_meta("of", _world.environment)


func _turn_off() -> void:
	_main.clear()
	_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	if is_instance_valid(_shown):
		_shown.show_in_mirror(false)
	_shown = null


## The host changed the weather or the hour: the sky is another one.
func refresh() -> void:
	_cam.environment = null
