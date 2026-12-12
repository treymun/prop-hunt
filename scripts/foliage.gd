class_name Foliage
extends RefCounted
## Procedural trees and bushes (quality pass 5). Replaces the old stacks of smooth spheres:
## a tapered, slightly leaning trunk with branches, and a crown of lumpy leaf clumps whose
## vertex colours carry the shading (lighter on top, darker underneath and inside). Every tree
## and bush on a map goes into one Builder, so a whole map's foliage is two meshes (bark and
## leaves) instead of four nodes per tree. Shapes come from the position, so they are the same
## on every peer and every run. Collision is unchanged (MapBuilder keeps the trunk cylinder).

const BARK := Color(0.36, 0.26, 0.17)
const LEAF_TONES: Array[Color] = [Color(0.24, 0.45, 0.22), Color(0.29, 0.5, 0.24), Color(0.2, 0.4, 0.21),
	Color(0.34, 0.5, 0.22)]

static var _ico_verts: PackedVector3Array = PackedVector3Array()
static var _ico_tris: PackedInt32Array = PackedInt32Array()


class Builder:
	var bark := SurfaceTool.new()
	var leaf := SurfaceTool.new()
	var noise := FastNoiseLite.new()
	var trees := 0
	var bushes := 0

	func _init() -> void:
		bark.begin(Mesh.PRIMITIVE_TRIANGLES)
		leaf.begin(Mesh.PRIMITIVE_TRIANGLES)
		noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		noise.frequency = 1.6
		noise.seed = 4242

	## A yard tree `height` metres tall standing at `base` (the old crowns reached ~height + 0.75).
	func tree(base: Vector3, height: float) -> void:
		trees += 1
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(Vector3i(roundi(base.x * 10.0), roundi(base.y * 10.0), roundi(base.z * 10.0)))
		var s := clampf(height / 6.0, 0.75, 1.7)
		var tone: Color = Foliage.LEAF_TONES[rng.randi() % Foliage.LEAF_TONES.size()]
		var lean := Vector3(rng.randf_range(-0.12, 0.12), 0, rng.randf_range(-0.12, 0.12)) * s
		var top := base + Vector3(0, height * 0.66, 0) + lean
		var bark_col := Foliage.BARK * rng.randf_range(0.85, 1.1)
		# trunk: a short flare at the foot, then the tapering stem
		Foliage._limb(bark, base + Vector3(0, -0.05, 0), base + Vector3(0, 0.45, 0) + lean * 0.1, 0.27 * s, 0.2 * s, bark_col)
		Foliage._limb(bark, base + Vector3(0, 0.4, 0) + lean * 0.1, top, 0.2 * s, 0.1 * s, bark_col)
		var crown := base + Vector3(0, height * 0.8, 0) + lean * 1.2
		var clumps: Array = [] # [centre, radius]
		var n := rng.randi_range(3, 5)
		var a0 := rng.randf() * TAU
		for i in n:
			var a := a0 + TAU * float(i) / float(n) + rng.randf_range(-0.35, 0.35)
			var from := base + Vector3(0, height * rng.randf_range(0.45, 0.6), 0) + lean * 0.8
			var dir := Vector3(cos(a), rng.randf_range(0.75, 1.25), sin(a)).normalized()
			var to := from + dir * height * rng.randf_range(0.26, 0.34)
			Foliage._limb(bark, from, to, 0.075 * s, 0.035 * s, bark_col)
			clumps.append([to + Vector3(0, 0.25 * s, 0), rng.randf_range(0.85, 1.05) * s])
		clumps.append([top + Vector3(0, 0.55 * s, 0), 1.05 * s])
		clumps.append([crown + Vector3(rng.randf_range(-0.3, 0.3), 0.75 * s, rng.randf_range(-0.3, 0.3)), 0.85 * s])
		for i in 4:
			var a := rng.randf() * TAU
			clumps.append([crown + Vector3(cos(a) * 0.7 * s, rng.randf_range(-0.2, 0.3) * s, sin(a) * 0.7 * s),
				rng.randf_range(0.7, 0.9) * s])
		for c: Array in clumps:
			Foliage._clump(leaf, noise, c[0], float(c[1]), Vector3(1.0, 0.86, 1.0), tone * rng.randf_range(0.92, 1.08),
				crown, height * 0.5, rng.randi())

	## A garden shrub of radius `radius` sitting on `base`.
	func bush(base: Vector3, radius: float) -> void:
		bushes += 1
		var r := maxf(radius, 0.2)
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(Vector3i(roundi(base.x * 10.0), 7, roundi(base.z * 10.0)))
		var tone: Color = Foliage.LEAF_TONES[rng.randi() % Foliage.LEAF_TONES.size()] * 0.95
		var centre := base + Vector3(0, r * 0.7, 0)
		Foliage._clump(leaf, noise, base + Vector3(0, r * 0.78, 0), r, Vector3(1.0, 0.82, 1.0), tone, centre, r * 1.2, rng.randi(), 0.4)
		var n := rng.randi_range(2, 4)
		for i in n:
			var a := rng.randf() * TAU
			var rr := r * rng.randf_range(0.55, 0.72)
			var p := base + Vector3(cos(a) * r * 0.55, rr * 0.75, sin(a) * r * 0.55)
			Foliage._clump(leaf, noise, p, rr, Vector3(1.0, 0.8, 1.0), tone * rng.randf_range(0.88, 1.1), centre, r * 1.2, rng.randi(), 0.4)

	func commit(parent: Node3D) -> void:
		if trees + bushes == 0:
			return
		var root := Node3D.new()
		root.name = "Foliage"
		parent.add_child(root)
		if trees > 0:
			var bm := MeshInstance3D.new()
			bm.name = "Bark"
			bm.mesh = bark.commit()
			bm.material_override = MapDetail.vertex_material("wood")
			root.add_child(bm)
		var lm := MeshInstance3D.new()
		lm.name = "Leaves"
		lm.mesh = leaf.commit()
		lm.material_override = MapLife.leaf_material() # sways in the wind
		lm.layers = MapLight.SWAYING
		root.add_child(lm)
		print("[PH] foliage: %d trees, %d bushes" % [trees, bushes])


## Tapered 8-sided limb from a (radius r0) to b (radius r1), with a cap on top.
static func _limb(st: SurfaceTool, a: Vector3, b: Vector3, r0: float, r1: float, col: Color) -> void:
	var axis := (b - a).normalized()
	var side := axis.cross(Vector3.FORWARD if absf(axis.y) > 0.9 else Vector3.UP)
	if side.length() < 0.01:
		side = Vector3.RIGHT
	side = side.normalized()
	var up2 := side.cross(axis).normalized()
	var segs := 8
	for i in segs:
		var t0 := TAU * float(i) / float(segs)
		var t1 := TAU * float(i + 1) / float(segs)
		var d0 := side * cos(t0) + up2 * sin(t0)
		var d1 := side * cos(t1) + up2 * sin(t1)
		var shade := 0.85 + 0.15 * (0.5 + 0.5 * d0.dot(Vector3(0.4, 0.3, 0.86).normalized()))
		var c := Color(col.r * shade, col.g * shade, col.b * shade)
		var p00 := a + d0 * r0
		var p01 := a + d1 * r0
		var p10 := b + d0 * r1
		var p11 := b + d1 * r1
		for v: Array in [[p00, d0], [p10, d0], [p11, d1], [p00, d0], [p11, d1], [p01, d1]]:
			st.set_color(c)
			st.set_normal(v[1])
			st.add_vertex(v[0])
		for v: Vector3 in [b, b + d1 * r1, b + d0 * r1]: # cap
			st.set_color(c)
			st.set_normal(axis)
			st.add_vertex(v)


## One lumpy leaf clump: a noise-displaced icosphere. Normals stay radial from the crown
## centre (soft, rounded light like a real canopy instead of faceted rock); colour darkens
## underneath and towards the inside of the crown.
static func _clump(st: SurfaceTool, noise: FastNoiseLite, c: Vector3, r: float, squash: Vector3, tone: Color,
		crown: Vector3, crown_r: float, salt: int, sway := 1.0) -> void:
	_ensure_ico()
	var off := Vector3(float(salt % 97), float(salt % 53), float(salt % 31)) * 3.1
	var pts := PackedVector3Array()
	var nrm := PackedVector3Array()
	var cols := PackedColorArray()
	pts.resize(_ico_verts.size())
	nrm.resize(_ico_verts.size())
	cols.resize(_ico_verts.size())
	for i in _ico_verts.size():
		var d: Vector3 = _ico_verts[i]
		var bump := noise.get_noise_3dv(d * 1.3 + off) * 0.22 + noise.get_noise_3dv(d * 3.4 + off) * 0.08
		var p := c + d * r * (1.0 + bump) * squash
		pts[i] = p
		var radial := (p - crown).normalized()
		nrm[i] = (radial * 0.55 + d * 0.45).normalized()
		var height_t := clampf(d.y * 0.5 + 0.5, 0.0, 1.0)
		var inner := clampf((p - crown).length() / maxf(crown_r, 0.1), 0.0, 1.0)
		var k := (0.72 + 0.34 * height_t) * (0.84 + 0.18 * inner) * (0.94 + bump * 0.5)
		cols[i] = Color(tone.r * k, tone.g * k, tone.b * k, sway * (0.35 + 0.65 * height_t)) # a = how far the wind moves it
	for t in range(0, _ico_tris.size(), 3):
		for j in 3:
			var vi := _ico_tris[t + j]
			st.set_color(cols[vi])
			st.set_normal(nrm[vi])
			st.add_vertex(pts[vi])


## Unit icosphere, subdivided twice (162 vertices, 320 triangles), built once.
static func _ensure_ico() -> void:
	if not _ico_verts.is_empty():
		return
	var t := (1.0 + sqrt(5.0)) / 2.0
	var verts: Array[Vector3] = []
	for v: Vector3 in [Vector3(-1, t, 0), Vector3(1, t, 0), Vector3(-1, -t, 0), Vector3(1, -t, 0),
			Vector3(0, -1, t), Vector3(0, 1, t), Vector3(0, -1, -t), Vector3(0, 1, -t),
			Vector3(t, 0, -1), Vector3(t, 0, 1), Vector3(-t, 0, -1), Vector3(-t, 0, 1)]:
		verts.append(v.normalized())
	var tris: Array = [0, 11, 5, 0, 5, 1, 0, 1, 7, 0, 7, 10, 0, 10, 11, 1, 5, 9, 5, 11, 4, 11, 10, 2,
		10, 7, 6, 7, 1, 8, 3, 9, 4, 3, 4, 2, 3, 2, 6, 3, 6, 8, 3, 8, 9, 4, 9, 5, 2, 4, 11, 6, 2, 10,
		8, 6, 7, 9, 8, 1]
	for _level in 2:
		var mids := {}
		var out: Array = []
		for i in range(0, tris.size(), 3):
			var a: int = tris[i]
			var b: int = tris[i + 1]
			var c: int = tris[i + 2]
			var ab := _mid(verts, mids, a, b)
			var bc := _mid(verts, mids, b, c)
			var ca := _mid(verts, mids, c, a)
			out.append_array([a, ab, ca, b, bc, ab, c, ca, bc, ab, bc, ca])
		tris = out
	_ico_verts = PackedVector3Array(verts)
	_ico_tris = PackedInt32Array(tris)


static func _mid(verts: Array[Vector3], mids: Dictionary, a: int, b: int) -> int:
	var key := Vector2i(mini(a, b), maxi(a, b))
	if mids.has(key):
		return mids[key]
	verts.append(((verts[a] + verts[b]) * 0.5).normalized())
	mids[key] = verts.size() - 1
	return verts.size() - 1
