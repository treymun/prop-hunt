class_name ViewArms
extends HunterBody
## The local player's own arms, holding the first-person gun (1.22.0). The same model as the character
## others see, cut down to its arms, so sleeves and hands match. Lives under the camera.
## The hands grip the gun exactly as in the third-person pose; only the elbows are free: each forearm runs
## partly straight on from the hand, partly towards a point below the screen. There is no shoulder: the upper arm is always out of view.

const SHOULDER_L := Vector3(-0.34, -0.58, 0.06)
const SHOULDER_R := Vector3(0.36, -0.46, 0.06)
const ARM_BONES := ["UpperArmL", "LowerArmL", "TwistAL", "TwistBL", "HandL", "UpperArmR", "LowerArmR", "TwistAR", "TwistBR", "HandR"]

static var _arm_meshes := {} # full mesh -> arms-only mesh


static func make_arms(scene: PackedScene) -> ViewArms:
	var a := ViewArms.new()
	a.name = "Arms"
	var m := scene.instantiate()
	a.add_child(m)
	a._bind(m)
	var looks: Array = [a.mesh.get_surface_override_material(0), a.mesh.get_surface_override_material(1)]
	if scene.resource_path.contains("tie"): # a black sleeve this close was a hole in the picture: show its folds
		if not _mats.has("sleeve"):
			var lit := (looks[0] as BaseMaterial3D).duplicate() as BaseMaterial3D
			lit.albedo_color = Color(1.35, 2.15, 2.3) # ...and take out its brown cast
			lit.roughness = 0.75
			_mats["sleeve"] = lit
		looks[0] = _mats["sleeve"]
	a.mesh.mesh = _only_arms(a.mesh)
	for i in 2:
		a.mesh.set_surface_override_material(i, looks[i])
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
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, full.surface_get_arrays(1), [], {}, full.surface_get_format(1) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS) # the hands, whole
	am.surface_set_material(1, full.surface_get_material(1))
	_arm_meshes[full] = am
	return am


## Once per physics frame, after the gun has been placed. Everything in camera space.
## `reload_s` seconds into the AK reload (-1 = not reloading), `mag` the loose magazine,
## `work` 0..1 how far the pump or bolt is back and `work_t` 0..1 through that move (-1 = no),
## `throwing` 0..1 through a grenade throw (-1 = no), `pull` 0..1 the squeeze of the trigger.
func hold(view: Node3D, kind: int, reload_s: float, mag: Node3D, work: float, work_t: float, throwing: float, pull: float) -> void:
	var g := view.transform
	if reload_s >= 0.0: # the hand goes down with the empty magazine and comes back with a full one
		reload_hands(g, reload_s, g * (mag.transform if mag else Transform3D.IDENTITY) * (HandPoses.GRIP["mag_left"] as Transform3D))
	else:
		gun_hands(g, kind, work, work_t, pull)
	if throwing >= 0.0:
		var go := smoothstep(0.2, THROW_RELEASE + 0.06, throwing)
		var p := Vector3(-0.27, -0.13, -0.43).lerp(Vector3(-0.1, 0.0, -0.66), go)
		var way := hand_basis(Vector3(0.25, 0.95, 0.15).lerp(Vector3(0.2, 0.25, -1.0), go), Vector3(-0.75, 0.0, 0.65).lerp(Vector3(-0.35, 1.0, 0.2), go))
		_throw_hand(Transform3D(way, p), throwing)
	_hold_ball(throwing >= 0.0 and throwing < THROW_RELEASE)
	_reach(B.UAR, _hand_r, SHOULDER_R)
	_reach(B.UAL, _hand_l, SHOULDER_L)
	_apply()


## Hand where `h` says, forearm towards `to`, upper arm on from there.
func _reach(ua: int, h: Transform3D, to: Vector3) -> void:
	var wrist := h.origin
	var l1 := _j[ua].distance_to(_j[ua + 1])
	var l2 := _j[ua + 1].distance_to(_j[ua + 2])
	var elbow := wrist + ((to - wrist).normalized() * 0.62 - h.basis.y * 0.38).normalized() * l2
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
	_set_hand(ua, h)
