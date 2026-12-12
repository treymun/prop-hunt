class_name ViewArms
extends HunterBody
## The local player's own arms, holding the first-person gun (1.22.0). The same model as the character
## others see, cut down to its arms, so sleeves and hands match. Lives under the camera.
## The hands are fixed to the gun exactly as in the third-person pose; only the elbows are free, pulled
## towards two points below the screen. There is no shoulder: the upper arm is always out of view.

const SHOULDER_L := Vector3(-0.16, -0.66, 0.0)
const SHOULDER_R := Vector3(0.36, -0.46, 0.06)
const ARM_BONES := ["UpperArmL", "LowerArmL", "HandL", "UpperArmR", "LowerArmR", "HandR"]

static var _arm_meshes := {} # full mesh -> arms-only mesh


static func make_arms(scene: PackedScene) -> ViewArms:
	var a := ViewArms.new()
	a.name = "Arms"
	var m := scene.instantiate()
	a.add_child(m)
	a._bind(m)
	a.mesh.mesh = _only_arms(a.mesh)
	a.mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	a.mesh.extra_cull_margin = 3.0
	for i in COUNT: # bones nothing is skinned to stay out of the way
		a._d[i] = Transform3D.IDENTITY
	return a


static func _only_arms(mi: MeshInstance3D) -> Mesh:
	var full := mi.mesh
	if _arm_meshes.has(full):
		return _arm_meshes[full]
	var arm_bind := {}
	for i in mi.skin.get_bind_count():
		var nm := str(mi.skin.get_bind_name(i))
		if nm == "":
			nm = (mi.get_node(mi.skeleton) as Skeleton3D).get_bone_name(mi.skin.get_bind_bone(i))
		if nm in ARM_BONES:
			arm_bind[i] = true
	var arr := full.surface_get_arrays(0)
	var bones: PackedInt32Array = arr[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
	var n := (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	var per := bones.size() / n
	var keep := PackedByteArray()
	keep.resize(n)
	for v in n:
		var w := 0.0
		for k in per:
			if arm_bind.has(bones[v * per + k]):
				w += weights[v * per + k]
		keep[v] = 1 if w > 0.2 else 0
		if keep[v] and w < 1.0: # the sleeve's edge also hung on the chest, which is not here
			for k in per:
				weights[v * per + k] = weights[v * per + k] / w if arm_bind.has(bones[v * per + k]) else 0.0
	var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var out := PackedInt32Array()
	for t in range(0, idx.size(), 3):
		if keep[idx[t]] and keep[idx[t + 1]] and keep[idx[t + 2]]:
			out.append_array([idx[t], idx[t + 1], idx[t + 2]])
	arr[Mesh.ARRAY_INDEX] = out
	arr[Mesh.ARRAY_WEIGHTS] = weights
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if per == 8 else 0)
	am.surface_set_material(0, full.surface_get_material(0))
	_arm_meshes[full] = am
	return am


## Once per physics frame, after the gun has been placed. Everything in camera space.
## `reload_s` seconds into the AK reload (-1 = not reloading), `mag` the loose magazine,
## `work` 0..1 how far the pump or bolt is back, `throwing` 0..1 through a grenade throw (-1 = no).
func hold(view: Node3D, kind: int, reload_s: float, mag: Node3D, work: float, throwing: float) -> void:
	var g := view.transform * Transform3D(Basis.IDENTITY, -HELD_AT[kind]) * _mount_rest.affine_inverse()
	var right := g
	var left := g
	if kind == 1:
		left = g * Transform3D(Basis.IDENTITY, Vector3(0, 0, Weapons.PUMP_TRAVEL * work))
	elif kind == 2 and work > 0.0:
		right = g * Transform3D(Basis.IDENTITY, Vector3(0.055, 0.1, 0.02 + 0.06 * work) * smoothstep(0.0, 0.3, work))
	if reload_s >= 0.0:
		left = _reload_grip(g, reload_s, mag)
	if throwing >= 0.0:
		var out := smoothstep(0.1, 0.45, throwing)
		var p := Vector3(-0.3, -0.12, -0.28).lerp(Vector3(-0.1, 0.0, -0.62), out)
		var h := Transform3D(Basis.from_euler(Vector3(0.9 - out * 1.5, 0.2, 0.35 - out * 0.3)), p) * Transform3D(Basis.IDENTITY, -_j[B.HAL])
		left = left.interpolate_with(h, smoothstep(0.0, 0.14, throwing) * (1.0 - smoothstep(0.62, 1.0, throwing)))
	_reach(B.UAR, right, SHOULDER_R)
	_reach(B.UAL, left, SHOULDER_L)
	_apply()


## The left hand takes the empty magazine down and away, brings a full one up, then goes back to its grip.
func _reload_grip(g: Transform3D, s: float, mag: Node3D) -> Transform3D:
	var mag_at := mag.transform if mag else Transform3D.IDENTITY
	var on_mag := g * _mount_rest * mag_at * Transform3D(Basis.from_euler(Vector3(0.25, 0.0, 0.2)), Vector3(-0.015, -0.17, 0.2)) * _mount_rest.affine_inverse()
	var x := g.interpolate_with(on_mag, smoothstep(0.0, 0.18, s))
	return x.interpolate_with(g, smoothstep(1.2, 1.42, s))


## Hand where `h` says, forearm towards `to`, upper arm on from there.
func _reach(ua: int, h: Transform3D, to: Vector3) -> void:
	var wrist := h * _j[ua + 2]
	var l1 := _j[ua].distance_to(_j[ua + 1])
	var l2 := _j[ua + 1].distance_to(_j[ua + 2])
	var elbow := wrist + (to - wrist).normalized() * l2
	var down := ((to - elbow).normalized() + Vector3(0, -0.5, 0.5)).normalized()
	var shoulder := elbow + down * l1
	var ax := (wrist - shoulder).normalized()
	var pole := elbow - shoulder
	pole -= ax * pole.dot(ax)
	if pole.length() < 0.01:
		pole = Vector3(-1 if ua == B.UAL else 1, 0, 0)
	var r := place(_j[ua], _j[ua + 1], _j[ua + 2], _elbow_rest(ua), shoulder, elbow, wrist, pole.normalized())
	_d[ua] = r[0]
	_d[ua + 1] = r[1]
	_d[ua + 2] = Transform3D(h.basis, wrist) * Transform3D(Basis.IDENTITY, -_j[ua + 2])
