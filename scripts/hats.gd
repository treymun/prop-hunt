class_name Hats
extends Node3D
## The hats of the locker (Progress.HATS), built in code. Origin = where the hat sits on a head 0.2 m wide.
##   People wear them in every scene; on a prop only those see one who may know who it is (player.gd `_show_hat`).

const HEAD := 0.2

static var _meshes := {} # hat -> [Mesh, propeller Mesh or null]
static var _crowns := {} # mesh path / prop -> where its top is

var _spin: MeshInstance3D


static func make(id: int) -> Hats:
	if id <= 0 or id >= Progress.HATS.size() or DisplayServer.get_name() == "headless":
		return null
	if not _meshes.has(id):
		_meshes[id] = _build(id)
	var h := Hats.new()
	h.name = "Hat"
	var mi := MeshInstance3D.new()
	mi.mesh = _meshes[id][0]
	h.add_child(mi)
	if _meshes[id][1] != null:
		h._spin = MeshInstance3D.new()
		h._spin.mesh = _meshes[id][1]
		h._spin.position.y = 0.135
		h.add_child(h._spin)
	MapWeather.dry(h)
	return h


func _process(delta: float) -> void:
	if _spin != null and is_visible_in_tree():
		_spin.rotate_y(delta * 7.0)


## Puts a hat on someone's head (or takes it off): it follows the head bone.
static func on_person(body: Node3D, sk: Skeleton3D, mesh: MeshInstance3D, id: int) -> void:
	var old := sk.get_node_or_null("HatBone")
	if old:
		sk.remove_child(old)
		old.queue_free()
	var hat := make(id)
	if hat == null:
		return
	var bone := sk.find_bone("Head")
	if bone < 0:
		hat.free()
		return
	var b := BoneAttachment3D.new()
	b.name = "HatBone"
	sk.add_child(b)
	b.bone_idx = bone
	b.add_child(hat)
	var top := _top(mesh.mesh, mesh.mesh.resource_path + str(body.get_child(0).scene_file_path), 0.05)
	var rest := sk.get_bone_global_rest(bone)
	var seat := Transform3D(Basis(Vector3.RIGHT, 0.1), Vector3(0, (top[0] as Vector3).y - 0.055, lerpf(rest.origin.z, (top[0] as Vector3).z, 0.6)))
	hat.transform = rest.affine_inverse() * seat


## A hat for a prop of kind `form`, standing on its highest part. The caller adds it to the model.
static func for_prop(vis: Node3D, form: int, id: int) -> Hats:
	var hat := make(id)
	if hat == null:
		return null
	var key := "prop%d" % form
	if not _crowns.has(key):
		var best := Vector3(0, -1, 0)
		var wide := 0.0
		for mi: MeshInstance3D in vis.find_children("*", "MeshInstance3D", true, false):
			if mi.mesh == null:
				continue
			var t := _top(mi.mesh, "", 0.04)
			var x := Transform3D.IDENTITY
			var n: Node = mi
			while n != vis and n is Node3D:
				x = (n as Node3D).transform * x
				n = n.get_parent()
			var p: Vector3 = x * (t[0] as Vector3)
			if p.y > best.y:
				best = p
				wide = float(t[1]) * x.basis.get_scale().x
		if best.y < 0.0:
			best = Vector3(0, PropLibrary.size(form).y, 0)
		_crowns[key] = [best, wide]
	var s := PropLibrary.size(form)
	var fit := clampf(minf(s.x, s.z) * 0.62 / HEAD, 0.35, 1.9)
	hat.scale = Vector3.ONE * minf(fit, maxf(float(_crowns[key][1]) * 2.2 / HEAD, 0.5))
	hat.position = (_crowns[key][0] as Vector3) - Vector3.UP * 0.012 * hat.scale.y
	return hat


## [the middle of the highest `band` metres of a mesh, how wide that part is]
static func _top(m: Mesh, key: String, band: float) -> Array:
	if key != "" and _crowns.has(key):
		return _crowns[key]
	var high := -INF
	var all: Array[PackedVector3Array] = []
	for i in m.get_surface_count():
		var v: PackedVector3Array = m.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]
		all.append(v)
		for p in v:
			high = maxf(high, p.y)
	var lo := Vector3(INF, high, INF)
	var hi := Vector3(-INF, high, -INF)
	for v in all:
		for p in v:
			if p.y > high - band:
				lo = Vector3(minf(lo.x, p.x), high, minf(lo.z, p.z))
				hi = Vector3(maxf(hi.x, p.x), high, maxf(hi.z, p.z))
	var out := [(lo + hi) * 0.5, maxf(minf(hi.x - lo.x, hi.z - lo.z), 0.02)]
	if key != "":
		_crowns[key] = out
	return out


# ------------------------------------------------------------------ the workshop

static func _mat(c: Color, rough := 0.8, metal := 0.0, glow := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = glow
	return m


## Turns a profile of (radius, height) points round the Y axis. `bend` moves each finished point.
static func _lathe(out: ArrayMesh, mat: Material, profile: Array, bend := Callable(), slices := Vector2i(0, 1), round_n := 40) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows := profile.size()
	for s in round_n + 1:
		var a := TAU * s / round_n
		for r in rows:
			var q: Vector2 = profile[r]
			var p := Vector3(sin(a) * q.x, q.y, cos(a) * q.x)
			if bend.is_valid():
				p = bend.call(p, a)
			st.set_uv(Vector2(float(s) / round_n, float(r) / maxi(rows - 1, 1)))
			st.add_vertex(p)
	for s in round_n:
		if slices.y > 1 and (s * slices.y / round_n) % 2 != slices.x: # only every other slice (a cap in two colours)
			continue
		for r in rows - 1:
			var i := s * rows + r
			for k: int in [i, i + rows, i + 1, i + 1, i + rows, i + rows + 1]:
				st.add_index(k)
	st.generate_normals()
	st.set_material(mat)
	st.commit(out)


static func _add(out: ArrayMesh, mat: Material, m: Mesh, at: Transform3D) -> void:
	var st := SurfaceTool.new()
	st.append_from(m, 0, at)
	st.set_material(mat)
	st.commit(out)


static func _ball(r: float) -> Mesh:
	return PropLibrary.part_mesh("sphere", Vector3(r * 2.0, r * 2.0, r * 2.0))


static func _build(id: int) -> Array:
	var out := ArrayMesh.new()
	var spin: ArrayMesh = null
	match id:
		1: # party hat
			var pink := _mat(Color(0.93, 0.16, 0.5), 0.5)
			var cone := func(a: float, b: float) -> Array:
				return [Vector2(lerpf(0.085, 0.004, a), a * 0.24), Vector2(lerpf(0.085, 0.004, b), b * 0.24)]
			for i in 6:
				_lathe(out, pink if i % 2 == 0 else _mat(Color(0.2, 0.75, 0.9), 0.5), cone.call(i / 6.0, (i + 1) / 6.0))
			_add(out, _mat(Color(1.0, 0.85, 0.15), 0.9), _ball(0.026), Transform3D(Basis.IDENTITY, Vector3(0, 0.245, 0)))
		2: # traffic cone
			var orange := _mat(Color(0.98, 0.33, 0.04), 0.6)
			_lathe(out, orange, [Vector2(0.105, 0.0), Vector2(0.076, 0.11)])
			_lathe(out, _mat(Color(0.95, 0.95, 0.95), 0.4), [Vector2(0.077, 0.11), Vector2(0.054, 0.19)])
			_lathe(out, orange, [Vector2(0.053, 0.19), Vector2(0.024, 0.3), Vector2(0.018, 0.305), Vector2(0.014, 0.28)])
			_add(out, orange, PropLibrary.part_mesh("box", Vector3(0.27, 0.018, 0.27)), Transform3D(Basis.IDENTITY, Vector3(0, 0.005, 0)))
		3: # cowboy hat
			var felt := _mat(Color(0.5, 0.3, 0.14), 0.95)
			var curl := func(p: Vector3, _a: float) -> Vector3:
				var out_r := maxf(Vector2(p.x, p.z).length() - 0.1, 0.0)
				var side := absf(p.x) / maxf(Vector2(p.x, p.z).length(), 0.001)
				return Vector3(p.x * (1.0 - 0.14 * out_r / 0.12), p.y + out_r * side * side * 0.75 - out_r * (1.0 - side) * 0.12, p.z * 1.12)
			_lathe(out, felt, [Vector2(0.098, 0.004), Vector2(0.14, 0.004), Vector2(0.18, 0.006), Vector2(0.215, 0.012), Vector2(0.215, 0.018),
				Vector2(0.18, 0.012), Vector2(0.14, 0.01), Vector2(0.098, 0.012)], curl)
			var dent := func(p: Vector3, _a: float) -> Vector3:
				var up := smoothstep(0.07, 0.14, p.y)
				return Vector3(p.x * (1.0 - 0.1 * up), p.y - 0.035 * up * exp(-pow(p.x / 0.022, 2.0)) + 0.012 * up * p.z / -0.1, p.z * 1.12)
			_lathe(out, felt, [Vector2(0.101, 0.0), Vector2(0.098, 0.05), Vector2(0.09, 0.1), Vector2(0.078, 0.132), Vector2(0.06, 0.144),
				Vector2(0.04, 0.147), Vector2(0.02, 0.147), Vector2(0.0, 0.147)], dent)
			_lathe(out, _mat(Color(0.12, 0.07, 0.04), 0.6), [Vector2(0.103, 0.008), Vector2(0.102, 0.034)],
				func(p: Vector3, _a: float) -> Vector3: return Vector3(p.x, p.y, p.z * 1.12))
		4: # chef's hat
			var linen := _mat(Color(0.96, 0.96, 0.94), 0.95)
			_lathe(out, linen, [Vector2(0.098, 0.0), Vector2(0.1, 0.085)])
			_lathe(out, linen, [Vector2(0.099, 0.08), Vector2(0.125, 0.11), Vector2(0.143, 0.15), Vector2(0.14, 0.19), Vector2(0.115, 0.222),
				Vector2(0.07, 0.235), Vector2(0.0, 0.232)], func(p: Vector3, a: float) -> Vector3:
					var k := 1.0 + 0.055 * sin(a * 11.0) * smoothstep(0.08, 0.14, p.y)
					return Vector3(p.x * k, p.y, p.z * k), Vector2i(0, 1), 88)
		5: # propeller cap
			var dome: Array = []
			for i in 9:
				var t := i / 8.0 * PI * 0.5
				dome.append(Vector2(cos(t) * 0.108, sin(t) * 0.105))
			_lathe(out, _mat(Color(0.86, 0.13, 0.1), 0.85), dome, Callable(), Vector2i(0, 8))
			_lathe(out, _mat(Color(0.98, 0.8, 0.1), 0.85), dome, Callable(), Vector2i(1, 8))
			_lathe(out, _mat(Color(0.1, 0.3, 0.75), 0.85), [Vector2(0.1, 0.004), Vector2(0.1, 0.012)], Callable(), Vector2i(0, 1))
			var peak := func(p: Vector3, _a: float) -> Vector3: # only the front half sticks out
				var f := maxf(-p.z, 0.0) / 0.11
				return Vector3(p.x, p.y - 0.02 * f, p.z * (1.0 + 0.75 * f) if p.z < 0.0 else p.z * 0.9)
			_lathe(out, _mat(Color(0.1, 0.3, 0.75), 0.8), [Vector2(0.09, 0.006), Vector2(0.112, 0.004), Vector2(0.112, 0.012), Vector2(0.09, 0.014)], peak)
			_add(out, _mat(Color(0.2, 0.2, 0.22), 0.4, 0.6), PropLibrary.part_mesh("cyl", Vector3(0.008, 0.04, 0.008)), Transform3D(Basis.IDENTITY, Vector3(0, 0.12, 0)))
			spin = ArrayMesh.new()
			for side in 2:
				_add(spin, _mat(Color(0.1, 0.6, 0.25) if side == 0 else Color(0.1, 0.3, 0.75), 0.5), PropLibrary.part_mesh("box", Vector3(0.085, 0.004, 0.026)),
					Transform3D(Basis(Vector3.UP, PI * side) * Basis(Vector3.RIGHT, 0.4), Vector3(0.045 * (1 - 2 * side), 0, 0)))
			_add(spin, _mat(Color(0.86, 0.13, 0.1), 0.5), _ball(0.011), Transform3D.IDENTITY)
		6: # viking helmet
			var iron := _mat(Color(0.5, 0.52, 0.55), 0.38, 0.85)
			var brass := _mat(Color(0.72, 0.5, 0.16), 0.35, 0.9)
			var shell: Array = []
			for i in 9:
				var t := i / 8.0 * PI * 0.5
				shell.append(Vector2(cos(t) * 0.112, 0.01 + sin(t) * 0.125))
			_lathe(out, iron, shell)
			_lathe(out, brass, [Vector2(0.112, -0.012), Vector2(0.119, -0.008), Vector2(0.119, 0.02), Vector2(0.11, 0.024)])
			_add(out, brass, PropLibrary.part_mesh("box", Vector3(0.016, 0.01, 0.07)), Transform3D(Basis.IDENTITY, Vector3(0, 0.133, 0)))
			var horn := _mat(Color(0.9, 0.85, 0.7), 0.5)
			for side: int in [-1, 1]: # each horn: a chain of ever thinner pieces, curving up
				var at := Vector3(0.1 * side, 0.06, 0)
				var lean := 1.25
				for k in 7:
					var r0 := lerpf(0.029, 0.004, k / 7.0)
					var r1 := lerpf(0.029, 0.004, (k + 1) / 7.0)
					var b := Basis(Vector3.BACK, -lean * side)
					_add(out, brass if k == 0 else horn, PropLibrary.part_mesh("frustum", Vector3(r0 * 2.0, 0.034, r1 * 2.0)), Transform3D(b, at + b.y * 0.015))
					at += b.y * 0.029
					lean -= 0.24
		7: # top hat
			var silk := _mat(Color(0.035, 0.035, 0.045), 0.35)
			_lathe(out, silk, [Vector2(0.1, 0.004), Vector2(0.16, 0.0), Vector2(0.163, 0.006), Vector2(0.1, 0.011)],
				func(p: Vector3, _a: float) -> Vector3: return p + Vector3.UP * pow(absf(p.x) / 0.16, 3.0) * 0.028)
			_lathe(out, silk, [Vector2(0.1, 0.004), Vector2(0.097, 0.1), Vector2(0.106, 0.2), Vector2(0.104, 0.206), Vector2(0.0, 0.207)])
			_lathe(out, _mat(Color(0.7, 0.06, 0.08), 0.5), [Vector2(0.1015, 0.01), Vector2(0.0995, 0.05)])
		8: # wizard hat
			var cloth := _mat(Color(0.22, 0.11, 0.5), 0.95)
			var limp := func(p: Vector3, a: float) -> Vector3:
				var h := maxf(p.y - 0.05, 0.0) / 0.3
				return Vector3(p.x + 0.1 * h * h * h, p.y - 0.05 * h * h * h + 0.008 * sin(a * 3.0) * (1.0 - h) * smoothstep(0.1, 0.19, Vector2(p.x, p.z).length()), p.z + 0.03 * h * h)
			_lathe(out, cloth, [Vector2(0.1, 0.004), Vector2(0.15, 0.0), Vector2(0.195, 0.002), Vector2(0.195, 0.007), Vector2(0.1, 0.012)], limp)
			_lathe(out, cloth, [Vector2(0.102, 0.0), Vector2(0.092, 0.06), Vector2(0.072, 0.13), Vector2(0.056, 0.18), Vector2(0.044, 0.22),
				Vector2(0.03, 0.27), Vector2(0.014, 0.32), Vector2(0.0, 0.345)], limp)
			var gold := _mat(Color(1.0, 0.82, 0.2), 0.4, 0.3, 0.35)
			_lathe(out, gold, [Vector2(0.1025, 0.012), Vector2(0.098, 0.034)])
			for k in 9: # stars: two thin crossed triangles look like one
				var a := k * 2.4
				var y := 0.06 + 0.02 * k
				var r := lerpf(0.094, 0.034, (y - 0.06) / 0.19)
				for turn in 2:
					var tri := PrismMesh.new()
					tri.size = Vector3(0.021, 0.018, 0.004)
					var p := limp.call(Vector3(sin(a) * r, y, cos(a) * r), a) as Vector3
					_add(out, gold, tri, Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.BACK, PI * turn), p))
		9: # crown
			var gold := _mat(Color(1.0, 0.72, 0.2), 0.22, 1.0, 0.06)
			var points := func(p: Vector3, a: float) -> Vector3:
				var k := p.y / 0.1
				var spike := absf(fposmod(a / TAU * 8.0, 1.0) - 0.5) * 2.0
				return Vector3(p.x * (1.0 + 0.14 * k), p.y * lerpf(0.5, 1.12, spike), p.z * (1.0 + 0.14 * k))
			_lathe(out, gold, [Vector2(0.103, 0.0), Vector2(0.104, 0.05), Vector2(0.105, 0.1), Vector2(0.1, 0.1), Vector2(0.098, 0.05), Vector2(0.098, 0.0)],
				points, Vector2i(0, 1), 64)
			_lathe(out, gold, [Vector2(0.104, 0.0), Vector2(0.109, 0.004), Vector2(0.109, 0.016), Vector2(0.104, 0.02)])
			_lathe(out, _mat(Color(0.55, 0.04, 0.1), 0.95), [Vector2(0.099, 0.012), Vector2(0.085, 0.05), Vector2(0.05, 0.072), Vector2(0.0, 0.078)])
			for k in 8:
				var a := TAU * k / 8.0
				_add(out, gold, _ball(0.0095), Transform3D(Basis.IDENTITY, Vector3(sin(a) * 0.119, 0.114, cos(a) * 0.119)))
				var gem := _mat([Color(0.85, 0.05, 0.1), Color(0.1, 0.35, 0.95), Color(0.05, 0.7, 0.3)][k % 3], 0.08, 0.2, 0.25)
				var b := a + TAU / 16.0
				_add(out, gem, _ball(0.0105), Transform3D(Basis.IDENTITY, Vector3(sin(b) * 0.107, 0.03, cos(b) * 0.107)))
		10: # halo
			var ring := TorusMesh.new()
			ring.inner_radius = 0.085
			ring.outer_radius = 0.112
			ring.rings = 40
			ring.ring_segments = 12
			_add(out, _mat(Color(1.0, 0.86, 0.35), 0.3, 0.2, 2.2), ring, Transform3D(Basis(Vector3.RIGHT, -0.12), Vector3(0, 0.16, 0)))
	return [out, spin]
