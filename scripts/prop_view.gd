class_name PropView
extends Node
## What a prop player sees of themselves (1.23.0). Only on the owner's own screen; nothing here is sent and
## nothing here moves the prop:
## - the camera rises and looks down a little when furniture hides the prop, or a wall pushes the view close
## - loose things and low furniture between the camera and the prop go glassy while they are in the way
## - where the prop is still covered its shape shows as a soft light outline
## Never walls: a wall, a door or anything as high as a person keeps its full look and still stops the camera
## arm, so the view never gets behind one. The eye never rises above EYE_MAX either: a tin can look over the
## counter it hides behind, not over the shelves.

const LIFTS := [0.0, 0.3, 0.6, 0.9]
const EYE_MAX := 1.95 # m above the feet the camera's pivot may rise to (unless the prop is taller itself)
const LOOK_DOWN := 0.46 # rad under the crosshair the prop may sit before the view tips down to it
const TILT_MAX := 0.42
const TILT_CLOSE := 1.15 # ...in careful mode: in a corner the view looks down on the prop from above
const GLASS := 0.74 # how see-through a thing in the way gets
const LOOK_EVERY := 0.1

# Your own prop where something stands in front of it: a faint even fill, then a light line round it.
# `covered`: the thing drawn at this pixel is nearer than the prop and is not a part of the prop itself.
const VEIL_COMMON := "
uniform sampler2D depth_tex : hint_depth_texture, repeat_disable, filter_nearest;
uniform vec4 tint : source_color = vec4(1.0, 0.95, 0.8, 1.0);
uniform float amount = 0.0;
uniform mat4 to_prop;
uniform vec3 half_size = vec3(0.5);
float covered(vec2 uv, float z, mat4 inv_proj, mat4 inv_view) {
	vec4 v = inv_proj * vec4(uv * 2.0 - 1.0, texture(depth_tex, uv).r, 1.0);
	v.xyz /= v.w;
	vec3 p = (to_prop * inv_view * vec4(v.xyz, 1.0)).xyz - vec3(0.0, half_size.y, 0.0);
	vec3 out_by = abs(p) - half_size;
	return smoothstep(0.02, 0.06, v.z - z) * step(0.012, max(out_by.x, max(out_by.y, out_by.z)));
}
"
const VEIL_FILL := "shader_type spatial;
render_mode unshaded, blend_mix, cull_back, depth_test_disabled, shadows_disabled, depth_draw_never, fog_disabled;
stencil_mode read, write, compare_not_equal, 9;" + VEIL_COMMON + "void fragment() {
	ALBEDO = tint.rgb;
	ALPHA = covered(SCREEN_UV, VERTEX.z, INV_PROJECTION_MATRIX, INV_VIEW_MATRIX) * amount * 0.2;
}"
const VEIL_LINE := "shader_type spatial;
render_mode unshaded, blend_mix, cull_back, depth_test_disabled, shadows_disabled, depth_draw_never, fog_disabled;
stencil_mode read, write, compare_not_equal, 9;" + VEIL_COMMON + "void vertex() {
	vec4 clip = PROJECTION_MATRIX * (MODELVIEW_MATRIX * vec4(VERTEX, 1.0));
	vec2 n = (PROJECTION_MATRIX * vec4(MODELVIEW_NORMAL_MATRIX * NORMAL, 0.0)).xy;
	n = length(n) > 0.0001 ? normalize(n) : vec2(0.0);
	clip.xy += n * (VIEWPORT_SIZE.y / 420.0) * 2.0 / VIEWPORT_SIZE * clip.w;
	POSITION = clip;
}
void fragment() {
	ALBEDO = tint.rgb;
	ALPHA = covered(SCREEN_UV, VERTEX.z, INV_PROJECTION_MATRIX, INV_VIEW_MATRIX) * amount * 0.8;
}"

var _lift := 0.0
var _want := 0.0
var _tilt := 0.0
var _hold := 0.0 # s before the view may sink again, so it does not bob along a row of crates
var _next := 0.0
var _cover := 0.0 # 0..1: how much of the prop is hidden
var _veil: Array[ShaderMaterial] = [] # the fill and the line
var _veil_now := 0.0
var _glass := {} # body -> [its meshes, how glassy it is now, whether it is in the way]
@onready var _p: CharacterBody3D = get_parent()


func _physics_process(delta: float) -> void:
	var arm: SpringArm3D = _p.spring
	if not _p.alive or not _p.is_prop_now() or arm.spring_length < 0.3:
		_rest(arm)
		return
	_next -= delta
	if _next <= 0.0:
		_next = LOOK_EVERY
		_look()
	_hold = maxf(_hold - delta, 0.0)
	_lift = lerpf(_lift, _want, 1.0 - exp(-delta * (5.0 if _want > _lift else 2.5)))
	_tilt = lerpf(_tilt, _tilt_for(_lift, arm.get_hit_length()), 1.0 - exp(-delta * 6.0))
	arm.position = _p.head.basis.inverse() * Vector3(0, _lift - _p.careful_drop(), 0)
	arm.rotation.x = -_tilt
	for b: Node3D in _glass.keys():
		var g: Array = _glass[b]
		if not is_instance_valid(b):
			_glass.erase(b)
			continue
		g[1] = move_toward(g[1], GLASS if g[2] else 0.0, delta * (4.0 if g[2] else 2.5))
		for m: GeometryInstance3D in g[0]:
			m.transparency = g[1]
		if g[1] <= 0.0:
			_glass.erase(b)
	_veil_now = move_toward(_veil_now, 1.0 if _cover > 0.1 else 0.0, delta * 4.0)
	if _p.prop_anim != null:
		if _veil_now > 0.0 and _veil.is_empty():
			for code: Array in [["veil_fill", VEIL_FILL], ["veil_line", VEIL_LINE]]:
				var m := ShaderMaterial.new()
				m.shader = Fx.shader(code[0], code[1])
				_veil.append(m)
			_veil[1].render_priority = 1
		if _veil_now > 0.0:
			var to_prop: Transform3D = _p.prop_anim.global_transform.affine_inverse()
			var half := PropLibrary.size(_p.current_form()) * 0.5
			for m in _veil:
				m.set_shader_parameter("amount", _veil_now)
				m.set_shader_parameter("to_prop", to_prop)
				m.set_shader_parameter("half_size", half)
		_p.prop_anim.set_veil(_veil, _veil_now > 0.0)


## Not a prop any more (or dead, or armed): everything back the way it was, at once.
func _rest(arm: SpringArm3D) -> void:
	if _lift != 0.0 or _tilt != 0.0 or _want != 0.0 or arm.position != Vector3.ZERO:
		arm.position = Vector3.ZERO
		arm.rotation.x = 0.0
		_lift = 0.0
		_want = 0.0
		_tilt = 0.0
	_cover = 0.0
	_veil_now = 0.0
	for b: Variant in _glass:
		if is_instance_valid(b):
			for m: GeometryInstance3D in _glass[b][0]:
				m.transparency = 0.0
	_glass.clear()


func _exit_tree() -> void:
	for b: Variant in _glass:
		if is_instance_valid(b):
			for m: GeometryInstance3D in _glass[b][0]:
				m.transparency = 0.0


## How far to tip down so the prop stays in the picture with the pivot `lift` higher and the arm `d` long.
## A player who looks up means to look up: the tip fades out with it.
func _tilt_for(lift: float, d: float) -> float:
	var look: float = _p.head.rotation.x
	var drop: float = _p._head_at.y + lift - _p.careful_drop() - PropLibrary.size(_p.current_form()).y * 0.5
	var below := atan2(drop - d * sin(look), maxf(d * cos(look), 0.05)) + look
	return clampf(below - LOOK_DOWN, 0.0, TILT_CLOSE if _p.careful else TILT_MAX) * clampf(1.0 - look / 0.35, 0.0, 1.0)


## Try the view from a few heights and take the lowest one that shows the prop well.
func _look() -> void:
	var space := _p.get_world_3d().direct_space_state
	var own: Array[RID] = [_p.get_rid()]
	var s := PropLibrary.size(_p.current_form())
	var feet := _p.global_position
	var side: Vector3 = _p.head.global_basis.x * (minf(s.x, s.z) * 0.36)
	# [point on the prop, how much it matters]
	var marks := [[feet + Vector3.UP * s.y * 0.9, 1.0], [feet + Vector3.UP * s.y * 0.55 + side, 0.7],
		[feet + Vector3.UP * s.y * 0.55 - side, 0.7], [feet + Vector3.UP * s.y * 0.2, 0.4]]
	var head: Vector3 = _p.head.global_position + Vector3.DOWN * _p.careful_drop()
	var top := maxf(EYE_MAX - _p._head_at.y, 0.0)
	var best := -9.0
	var want := 0.0
	var cam := Vector3.ZERO
	var seen := 1.0
	for l: float in LIFTS:
		var lift := minf(l, top)
		if l > 0.0 and lift < l - 0.29:
			break
		var up := PhysicsRayQueryParameters3D.create(head, head + Vector3.UP * (lift + 0.22), PH.LAYER_WORLD, own)
		if lift > 0.0 and not space.intersect_ray(up).is_empty():
			break # a ceiling or a shelf board right above
		var eye := _eye(space, own, head + Vector3.UP * lift, lift)
		var sum := 0.0
		for m: Array in marks:
			sum += float(m[1]) * _clear(space, own, eye, m[0])
		sum /= 2.8
		var worth := sum - lift * 0.22 + (0.06 if absf(lift - _want) < 0.05 else 0.0)
		if _p.careful: # squeezed against the prop one sees nothing of where it stands
			worth -= 0.6 * clampf(1.0 - eye.distance_to(feet + Vector3.UP * s.y * 0.5) / (_p.careful_distance() * 0.7), 0.0, 1.0)
		if worth > best + 0.02:
			best = worth
			want = lift
			cam = eye
			seen = sum
		if sum > 0.97 and l == 0.0 and worth > 0.9:
			break
	if want >= _want:
		_hold = 0.8
		_want = want
	elif _hold <= 0.0:
		_want = want
	_cover = 1.0 - seen
	_find_glass(space, own, cam, feet + Vector3.UP * s.y * 0.5, minf(s.x, minf(s.y, s.z)))


## Where the camera ends up with its pivot at `pivot`: the same arm, stopped by the same things.
func _eye(space: PhysicsDirectSpaceState3D, own: Array[RID], pivot: Vector3, lift: float) -> Vector3:
	var d: float = _p.spring.spring_length
	var eye := pivot
	for i in 2: # the tip depends on the arm's length and the other way round
		var tip: float = _p.head.rotation.x - _tilt_for(lift, d)
		var back := Basis(Vector3.UP, _p.head.global_rotation.y) * Basis(Vector3.RIGHT, tip).z
		var far: float = _p.spring.spring_length
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(pivot, pivot + back * (far + 0.2), PH.LAYER_WORLD, own))
		d = far if hit.is_empty() else maxf(pivot.distance_to(hit["position"]) - 0.2, 0.05)
		eye = pivot + back * d
	return eye


## 1 = plain to see from `eye`, 0 = hidden, between the two = behind something that can go glassy.
func _clear(space: PhysicsDirectSpaceState3D, own: Array[RID], eye: Vector3, at: Vector3) -> float:
	var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(eye, at, PH.LAYER_WORLD | PH.LAYER_SHOTS, own))
	if hit.is_empty():
		return 1.0
	return 0.55 if _loose(hit["collider"]) else 0.0


## Things that may go see-through: every object you could turn into, stock and dressing that looks like one,
## and furniture lower than a person (MapBuilder marks those blocks).
static func _loose(c: Object) -> bool:
	var n := c as Node
	return n != null and (n.is_in_group("decoy") or n.is_in_group("lookalike") or n.is_in_group("furniture"))


func _find_glass(space: PhysicsDirectSpaceState3D, own: Array[RID], eye: Vector3, at: Vector3, thick: float) -> void:
	for b: Variant in _glass:
		_glass[b][2] = false
	var line := at - eye
	var length := line.length()
	if length < 0.3:
		return
	var rod := CapsuleShape3D.new()
	rod.radius = clampf(thick * 0.3, 0.05, 0.25)
	rod.height = maxf(length - thick * 0.5, rod.radius * 2.0 + 0.01)
	var y := line / length
	var x := y.cross(Vector3.UP if absf(y.y) < 0.95 else Vector3.RIGHT).normalized()
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = rod
	q.transform = Transform3D(Basis(x, y, x.cross(y)), eye + y * rod.height * 0.5)
	q.collision_mask = PH.LAYER_WORLD | PH.LAYER_SHOTS
	q.exclude = own
	for hit: Dictionary in space.intersect_shape(q, 24):
		var b := hit["collider"] as Node3D
		if not _loose(b) or b is CharacterBody3D:
			continue
		if not _glass.has(b):
			var meshes: Array[GeometryInstance3D] = []
			_meshes(b, meshes)
			_glass[b] = [meshes, 0.0, true]
		_glass[b][2] = true


static func _meshes(n: Node, out: Array[GeometryInstance3D]) -> void:
	if n is GeometryInstance3D:
		out.append(n)
	for c in n.get_children():
		_meshes(c, out)
