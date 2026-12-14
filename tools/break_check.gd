extends SceneTree
## Is every prop ready to break (PropBreak, 1.29.0)? For each one: its pieces are there, closed and neither too few nor too many; put together
## they are the prop (same box, same skin in the same place with the same picture on it, nothing missing), and none of them is nearly a prop by itself;
## shot against a wall with somebody to make room for, they land, calm down, stay this side of the wall and are gone in time. Then the pieces a new prop gets without baking (BreakFallback), the size of assets/breaks/, and whether this check still sees a fault.
##   godot --headless --path . -s tools/break_check.gd [-- --only=Crate,Mug] [--all]    (--all = a line for every prop)
## Ends with "[PH] break check: OK" or FAIL.

const FEWEST := 4
const MOST_MB := 25.5
const NEAR := 0.004 # m a skin may be off (and a 200th of the prop: places are stored with 12 bits)
const RAYS := 2000
const LOST := 0.02 # of its skin may be missing; thin rods and wires lose a little more where they are closed:
const LOSE_MORE := {"Bicycle": 0.075, "Cable Spool": 0.075, "Music Stand": 0.06, "Guitar Stand": 0.05, "Floor Mirror": 0.045, "Floor Lamp": 0.04, "Ironing Board": 0.04, "Traffic Sign": 0.035}
const BOX := 0.7 # no piece may be more than this of the prop along all three ways: it would still look like a prop
const FALLBACKS := ["Crate", "Mug", "Sofa", "Potted Plant", "Cone", "Wardrobe", "Can Stack", "Bicycle"]

var _space: PhysicsDirectSpaceState3D
var _was: CollisionShape3D # the prop itself
var _now: CollisionShape3D # its pieces
var _rng := RandomNumberGenerator.new()


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else ""
	var world := Node3D.new()
	root.add_child(world)
	_was = _body(world, 1)
	_now = _body(world, 2)
	_space = root.get_world_3d().direct_space_state
	var bad := 0
	var bytes := 0
	var pieces := 0
	var ready: Array[int] = []
	for id in PropLibrary.count():
		var what := PropLibrary.prop_name(id)
		if args.has("only") and not str(args["only"]).split(",").has(what):
			continue
		if not ResourceLoader.exists(BreakData.path(id)):
			print("[PH] break check: %s has no pieces (python tools/bake_breaks.py \"%s\")" % [what, what])
			bad += 1
			continue
		bytes += FileAccess.get_file_as_bytes(BreakData.path(id)).size()
		var d := load(BreakData.path(id)) as BreakData
		_rng.seed = id
		var faults: PackedStringArray = await _faults(id, d)
		pieces += d.centre.size()
		if not faults.is_empty():
			bad += 1
			print("[PH] break check: %s: %s" % [what, ", ".join(faults)])
		else:
			ready.append(id)
			if args.has("all"):
				print("[PH] %s: %d pieces, fine" % [what, d.centre.size()])
	bad += await _fly(world, ready)
	bad += await _corner(world, ready)
	for what: String in FALLBACKS:
		var id := _id(what)
		var faults: PackedStringArray = await _faults(id, _fallback(id), true)
		if not faults.is_empty():
			bad += 1
			print("[PH] break check: %s without baked pieces: %s" % [what, ", ".join(faults)])
	var mb := (bytes + FileAccess.get_file_as_bytes(BreakData.DIR + "insides.png").size()) / 1048576.0
	if mb > MOST_MB:
		bad += 1
		print("[PH] break check: assets/breaks/ has grown to %.1f MB" % mb)
	if not args.has("only"):
		bad += await _self_test()
	print("[PH] %d pieces, %.1f MB" % [pieces, mb])
	print("[PH] break check: %s" % ("OK" if bad == 0 else "FAIL (%d)" % bad))
	quit(0 if bad == 0 else 1)


func _body(world: Node, layer: int) -> CollisionShape3D:
	var b := StaticBody3D.new()
	b.collision_layer = 1 << (9 + layer)
	b.collision_mask = 0
	var c := CollisionShape3D.new()
	b.add_child(c)
	world.add_child(b)
	return c


func _id(what: String) -> int:
	for id in PropLibrary.count():
		if PropLibrary.prop_name(id) == what:
			return id
	return 0


func _fallback(id: int) -> BreakData:
	var src: Array = []
	var vis := PropLibrary.make_visual(id)
	Fx._collect(vis, Transform3D(), src)
	vis.free()
	var look: Array = BreakFallback.LOOKS.get(PropFeel.material(id), BreakFallback.LOOKS["plastic"])
	return BreakFallback.build(BreakFallback.pieces(id, src, PropLibrary.size(id), look, Color.WHITE), Color.WHITE)


## What is wrong with the pieces `d` of prop `id`. `rough` = those of the fallback: only the skin has to be right.
func _faults(id: int, d: BreakData, rough := false) -> PackedStringArray:
	var out: PackedStringArray = []
	var n := d.centre.size()
	if n < FEWEST or n > PropBreak.MOST:
		out.append("%d pieces" % n)
	for list: int in [d.reach.size(), d.mass.size(), d.spread.size(), d.stuff.size(), d.tone.size(), d.bow_turn.size(), d.bow_shape.size(), d.points.size() / BreakData.POINTS]:
		if list != n:
			out.append("its tables do not fit together")
			return out
	for i in n:
		if d.stuff[i] >= PropBreak.STUFF.size() or d.mass[i] <= 0.0 or d.reach[i] <= 0.0 or not d.centre[i].is_finite():
			out.append("piece %d has no proper weight or stuff" % i)
	# the prop itself
	var src: Array = []
	var vis := PropLibrary.make_visual(id)
	Fx._collect(vis, Transform3D(), src)
	vis.free()
	var old := PackedVector3Array()
	var old_uv := PackedVector2Array()
	var old_of := PackedInt32Array()
	for s in src.size():
		_triangles(src[s][0], src[s][1], s, old, old_uv, old_of)
	# its pieces, put together again
	var all := PackedVector3Array() # (skin only)
	var all_uv := PackedVector2Array()
	var all_of := PackedInt32Array()
	var lean := PackedVector3Array() # per piece: the sum of its faces, each as long as it is big: 0 = closed
	var area := PackedFloat32Array()
	var volume := PackedFloat32Array()
	var skin := PackedFloat32Array() # how much of its area the prop itself shows
	var low := PackedVector3Array()
	var high := PackedVector3Array()
	low.resize(n)
	high.resize(n)
	low.fill(Vector3.INF)
	high.fill(-Vector3.INF)
	skin.resize(n)
	lean.resize(n)
	area.resize(n)
	volume.resize(n)
	var box := AABB(d.centre[0] if n > 0 else Vector3.ZERO, Vector3.ZERO)
	for s in d.mesh.get_surface_count():
		var of := int(d.mesh.surface_get_name(s))
		var a := d.mesh.surface_get_arrays(s)
		var at: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
		var color: PackedColorArray = a[Mesh.ARRAY_COLOR]
		var c0: PackedByteArray = a[Mesh.ARRAY_CUSTOM0]
		var index: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		for t in range(0, index.size(), 3):
			var i := index[t]
			var p := c0[i * 4]
			if p >= n:
				out.append("a corner of piece %d of %d" % [p, n])
				return out
			var u := at[i]
			var v := at[index[t + 1]]
			var w := at[index[t + 2]]
			var big := (w - u).cross(v - u) * 0.5
			low[p] = low[p].min(u).min(v).min(w)
			high[p] = high[p].max(u).max(v).max(w)
			lean[p] += big
			area[p] += big.length()
			volume[p] += u.dot(w.cross(v)) / 6.0
			if color[i].a < 0.002:
				skin[p] += big.length()
				for j in 3:
					all.append(at[index[t + j]] + d.centre[p])
					all_uv.append(uv[index[t + j]])
				all_of.append(of)
				box = box.expand(u + d.centre[p]).expand(v + d.centre[p]).expand(w + d.centre[p])
	for i in n:
		if area[i] <= 0.0:
			out.append("piece %d is empty" % i)
		elif lean[i].length() > area[i] * 0.01:
			out.append("piece %d is open (%d%%)" % [i, roundi(lean[i].length() / area[i] * 100.0)])
		elif volume[i] < area[i] * 0.00007 and not rough:
			out.append("piece %d is as thin as a picture, or inside out" % i)
		elif volume[i] < area[i] * 0.0005 and skin[i] < area[i] * 0.02 and not rough:
			out.append("piece %d is only a hairline of an inner wall" % i)
	var whole := AABB(old[0], Vector3.ZERO)
	for p in old:
		whole = whole.expand(p)
	for i in n:
		var share := (high[i] - low[i]) / whole.size
		if minf(share.x, minf(share.y, share.z)) > BOX and not rough:
			out.append("piece %d is nearly as big as the prop" % i)
	var off := maxf((box.position - whole.position).length(), (box.end - whole.end).length())
	if off > 0.01 + whole.size.length() * 0.01:
		out.append("its pieces make a box %.0f mm off" % (off * 1000.0))
	# the same skin in the same place with the same picture
	var near := NEAR + whole.size.length() / 200.0
	var zoom := 3.0 / whole.size.length() # (the physics engine throws tiny triangles away)
	old = Transform3D(Basis.from_scale(Vector3.ONE * zoom), Vector3.ZERO) * old
	all = Transform3D(Basis.from_scale(Vector3.ONE * zoom), Vector3.ZERO) * all
	near *= zoom
	_was.shape = _concave(old)
	_now.shape = _concave(all)
	await physics_frame
	await physics_frame
	var lost := _missing(old, old_uv, old_of, all, all_uv, all_of, near)
	if lost > (0.08 if rough else float(LOSE_MORE.get(PropLibrary.prop_name(id), LOST))):
		out.append("%d%% of its skin is missing or looks different" % roundi(lost * 100.0))
	return out


func _triangles(a: Array, xf: Transform3D, of: int, places: PackedVector3Array, uvs: PackedVector2Array, ofs: PackedInt32Array) -> void:
	var at: PackedVector3Array = xf * (a[Mesh.ARRAY_VERTEX] as PackedVector3Array)
	var uv := PackedVector2Array()
	if a[Mesh.ARRAY_TEX_UV] != null:
		uv = a[Mesh.ARRAY_TEX_UV]
	uv.resize(at.size())
	var index := PackedInt32Array()
	if a[Mesh.ARRAY_INDEX] != null:
		index = a[Mesh.ARRAY_INDEX]
	if index.is_empty():
		index = PackedInt32Array(range(at.size()))
	for t in range(0, index.size() - 2, 3):
		if (at[index[t + 1]] - at[index[t]]).cross(at[index[t + 2]] - at[index[t]]).length_squared() < 1e-16:
			continue
		for j in 3:
			places.append(at[index[t + j]])
			uvs.append(uv[index[t + j]])
		ofs.append(of)


func _concave(faces: PackedVector3Array) -> ConcavePolygonShape3D:
	var shape := ConcavePolygonShape3D.new()
	shape.backface_collision = true
	shape.set_faces(faces)
	return shape


## How much of the skin of the prop `a` that one can see has no like among its pieces `b`: RAYS spots, big faces more often.
func _missing(a: PackedVector3Array, a_uv: PackedVector2Array, a_of: PackedInt32Array, b: PackedVector3Array, b_uv: PackedVector2Array, b_of: PackedInt32Array,
		near: float) -> float:
	var sums := PackedFloat32Array()
	var sum := 0.0
	for t in range(0, a.size(), 3):
		sum += (a[t + 1] - a[t]).cross(a[t + 2] - a[t]).length()
		sums.append(sum)
	var bad := 0
	var seen := 0
	for i in RAYS * 4:
		if seen >= RAYS:
			break
		var t := mini(sums.bsearch(_rng.randf() * sum), sums.size() - 1) * 3
		var x := sqrt(_rng.randf())
		var y := _rng.randf()
		var k := Vector3(1.0 - x, x * (1.0 - y), x * y)
		var at := a[t] * k.x + a[t + 1] * k.y + a[t + 2] * k.z
		var uv := a_uv[t] * k.x + a_uv[t + 1] * k.y + a_uv[t + 2] * k.z
		var way := (a[t + 1] - a[t]).cross(a[t + 2] - a[t]).normalized()
		if not _space.intersect_ray(PhysicsRayQueryParameters3D.create(at - way * 0.0005, at - way * 0.3, 1 << 10)).is_empty():
			continue # (covered by another bit of the prop)
		seen += 1
		var fine := false
		var skip := 0.0
		for tries in 4: # (two skins may lie on top of one another)
			var q := PhysicsRayQueryParameters3D.create(at + way * (near - skip), at - way * near, 1 << 11)
			q.hit_back_faces = true
			var hit := _space.intersect_ray(q)
			if hit.is_empty():
				break
			var f: int = int(hit["face_index"]) * 3
			var p: Vector3 = hit["position"]
			var g := Geometry3D.get_triangle_barycentric_coords(p, b[f], b[f + 1], b[f + 2])
			var there := b_uv[f] * g.x + b_uv[f + 1] * g.y + b_uv[f + 2] * g.z
			# (a place may be off by `near`, so may the picture: as much as it moves over that distance, plus a little)
			var run := (b_uv[f + 1] - b_uv[f]).length() / maxf((b[f + 1] - b[f]).length(), 0.0001) + (b_uv[f + 2] - b_uv[f]).length() / maxf((b[f + 2] - b[f]).length(), 0.0001)
			if b_of[f / 3] == a_of[t / 3] and (there - uv).length() < 0.006 + run * near * 0.6:
				fine = true
				break
			skip = near - (p - at).dot(way) + 0.0001
			if skip > near * 2.0:
				break
		bad += 0 if fine else 1
	return float(bad) / maxi(seen, 1)


# ------------------------------------------------------------------ in flight

## Every prop of `ids` is shot, each on its own spot of one big floor. Returns how many of them did not do as they should.
func _fly(world: Node3D, ids: Array[int]) -> int:
	var ground := StaticBody3D.new()
	ground.collision_layer = PH.LAYER_WORLD
	var shape := CollisionShape3D.new()
	shape.shape = WorldBoundaryShape3D.new()
	ground.add_child(shape)
	world.add_child(ground)
	await physics_frame
	var bad := 0
	var all := 0
	var fast := 0
	var restless := {}
	for from in range(0, ids.size(), 24):
		var flying := {}
		for j in range(from, mini(from + 24, ids.size())):
			var id := ids[j]
			var k := PropBreak.Kit.new()
			k.id = id
			k.data = load(BreakData.path(id))
			var xf := Transform3D(Basis(Vector3.UP, float(j)), Vector3(j % 24 * 40.0, 0, 0))
			var s := PropLibrary.size(id)
			flying[id] = PropBreak.start(world, k, xf, xf.origin + Vector3(-s.x * 0.4, s.y * 0.6, 0), Vector3(3, 0, 0), ["bullet", "shot", "blast"][j % 3], 1.0)
		for i in roundi(PH.BREAK_TIME * 0.8 * 60.0):
			await physics_frame
		for id: int in flying:
			var b: PropBreak = flying[id]
			var up := 0
			for i in b._n:
				all += 1
				if b._still[i] == 0 and b._vel[i].length() > 0.6:
					fast += 1
					var what := PropLibrary.prop_name(id)
					restless[what] = int(restless.get(what, 0)) + 1
				var low := INF
				for p in b._pts[i]:
					low = minf(low, (b._rot[i] * p + b._pos[i]).y)
				if low < -0.08 or b._pos[i].length() > 14.0 or not b._pos[i].is_finite():
					bad += 1
					print("[PH] break check: %s: piece %d ended up at %s" % [PropLibrary.prop_name(id), i, b._pos[i]])
					break
				up += 1 if low > 0.25 else 0
			if up > b._n * 0.2:
				bad += 1
				print("[PH] break check: %s: %d of %d pieces are still in the air after %.1f s" % [PropLibrary.prop_name(id), up, b._n, b._age])
		for i in roundi(PH.BREAK_TIME * 0.2 * 60.0) + 4:
			await physics_frame
		await process_frame
		for id: int in flying:
			if is_instance_valid(flying[id]):
				bad += 1
				print("[PH] break check: %s: its pieces are still there after %.1f s" % [PropLibrary.prop_name(id), PH.BREAK_TIME])
	ground.free()
	if fast > all * 0.05:
		bad += 1
		print("[PH] break check: %d of %d pieces still move about when they should go: %s" % [fast, all, restless])
	return bad


## The biggest props with their back to a wall, a camera in front and somebody inside to make room for: no piece may get behind the wall, and
## none may stand about in front of them.
func _corner(world: Node3D, ids: Array[int]) -> int:
	var big := ids.duplicate()
	big.sort_custom(func(a: int, b: int) -> bool: return PropLibrary.size(a).length() > PropLibrary.size(b).length())
	big = big.filter(func(id: int) -> bool: return PropLibrary.size(id).length() < 3.0).slice(0, 12) # (not the car: it does not stand at walls)
	var ground := StaticBody3D.new()
	ground.collision_layer = PH.LAYER_WORLD
	var flat := CollisionShape3D.new()
	flat.shape = WorldBoundaryShape3D.new()
	ground.add_child(flat)
	world.add_child(ground)
	var cam := Camera3D.new()
	world.add_child(cam)
	cam.position = Vector3(0, 1.6, 0)
	cam.make_current()
	var bad := 0
	for from in range(0, big.size(), 6):
		var stage := Node3D.new()
		world.add_child(stage)
		var flying: Array = [] # [id, its pieces, the wall]
		for j in range(from, mini(from + 6, big.size())):
			var id: int = big[j]
			var s := PropLibrary.size(id)
			var way := Vector3(sin(j * TAU / 6.0), 0, cos(j * TAU / 6.0))
			var xf := Transform3D(Basis(Vector3.UP, atan2(-way.x, -way.z)), way * 4.0)
			var wall := StaticBody3D.new()
			wall.collision_layer = PH.LAYER_WORLD
			var block := CollisionShape3D.new()
			block.shape = BoxShape3D.new()
			(block.shape as BoxShape3D).size = Vector3(5, 5, 0.2)
			wall.add_child(block)
			stage.add_child(wall)
			wall.global_transform = Transform3D(xf.basis, xf.origin + way * (s.z * 0.5 + 0.18) + Vector3.UP * 2.0)
			var who := PropLibrary.make_lobby_visual(j % 8)
			stage.add_child(who)
			who.global_transform = xf
			flying.append([id, xf, Plane(-way, xf.origin + way * (s.z * 0.5 + 0.08)), who, null])
		await physics_frame
		await physics_frame
		for f: Array in flying:
			var k := PropBreak.Kit.new()
			k.id = f[0]
			k.data = load(BreakData.path(f[0]))
			var xf: Transform3D = f[1]
			var way := -(f[2] as Plane).normal
			f[4] = PropBreak.start(world, k, xf, xf.origin - way * 0.2 + Vector3.UP, way, "shot", 1.0)
			(f[4] as PropBreak).keep_off(f[3])
		var lost := {}
		for t in roundi(PH.BREAK_TIME * 0.8 * 60.0):
			await physics_frame
			for f: Array in flying:
				var b: PropBreak = f[4]
				for i in b._n:
					if (f[2] as Plane).distance_to(b.global_position + b._pos[i]) < -0.05 and (b._pos[i]).length() < 2.4:
						lost[[f[0], i]] = true
		for id_piece: Array in lost:
			bad += 1
			print("[PH] break check: %s: piece %d went through a wall" % [PropLibrary.prop_name(id_piece[0]), id_piece[1]])
		for f: Array in flying:
			var b: PropBreak = f[4]
			var hide := 0
			for i in b._n:
				var top := 0.0
				for p in b._pts[i]:
					top = maxf(top, (b._rot[i] * p + b._pos[i]).y)
				hide += 1 if top > 1.0 and b._pos[i].dot((f[2] as Plane).normal) > 0.0 and Vector2(b._pos[i].x, b._pos[i].z).length() < 0.6 else 0
			if hide > 1:
				bad += 1
				print("[PH] break check: %s: %d pieces still stand in front of whoever fell out" % [PropLibrary.prop_name(f[0]), hide])
			b.free()
		stage.free()
		await physics_frame
	cam.free()
	ground.free()
	return bad


# ------------------------------------------------------------------ does this check still see anything?

func _self_test() -> int:
	var bad := 0
	for row: Array in [["Crate", "an open piece"], ["Crate", "the wrong picture"], ["Crate", "a piece out of place"], ["Crate", "a piece missing"], ["TV", "a piece missing"], ["Scooter", "a piece missing"], ["Couch", "a piece missing"]]:
		var id := _id(row[0])
		var fault: String = row[1]
		var good := load(BreakData.path(id)) as BreakData
		var d := good.duplicate(true) as BreakData
		var m := ArrayMesh.new()
		var victim := 0
		for i in d.mass.size():
			victim = i if d.mass[i] > d.mass[victim] else victim
		if fault == "a piece missing": # not the biggest: the middle one of those that show
			var shown := _skins(good)
			var by_size := range(shown.size()).filter(func(i: int) -> bool: return shown[i] > 0.0)
			by_size.sort_custom(func(a: int, b: int) -> bool: return shown[a] > shown[b])
			victim = by_size[by_size.size() / 2]
		for s in good.mesh.get_surface_count():
			var a := good.mesh.surface_get_arrays(s)
			var color: PackedColorArray = a[Mesh.ARRAY_COLOR]
			var c0: PackedByteArray = a[Mesh.ARRAY_CUSTOM0]
			var index := PackedInt32Array()
			var old: PackedInt32Array = a[Mesh.ARRAY_INDEX]
			for t in range(0, old.size(), 3):
				var mine := c0[old[t] * 4] == victim
				if mine and (fault == "a piece missing" or (fault == "an open piece" and color[old[t]].a > 0.002)):
					continue
				index.append_array(old.slice(t, t + 3))
			a[Mesh.ARRAY_INDEX] = index
			if fault == "the wrong picture":
				var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
				for i in uv.size():
					uv[i] += Vector2(0.05, 0.0)
				a[Mesh.ARRAY_TEX_UV] = uv
			BreakData.add_surface(m, a)
			m.surface_set_name(s, good.mesh.surface_get_name(s))
		d.mesh = m
		if fault == "a piece out of place":
			d.centre[victim] += (d.centre[victim] - Vector3(0, 0.4, 0)).normalized() * 0.1
		var found: PackedStringArray = await _faults(id, d)
		if found.is_empty() or fault == "a piece missing" and not ", ".join(found).contains("of its skin is missing"): # (its tables are still there, a real loss has none)
			bad += 1
			print("[PH] break check: does not see %s of the %s any more" % [fault, row[0]])
	return bad


## How much of the prop's own skin each piece of `d` shows.
func _skins(d: BreakData) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(d.centre.size())
	for s in d.mesh.get_surface_count():
		var a := d.mesh.surface_get_arrays(s)
		var at: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var color: PackedColorArray = a[Mesh.ARRAY_COLOR]
		var c0: PackedByteArray = a[Mesh.ARRAY_CUSTOM0]
		var index: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		for t in range(0, index.size(), 3):
			if color[index[t]].a < 0.002:
				out[c0[index[t] * 4]] += (at[index[t + 2]] - at[index[t]]).cross(at[index[t + 1]] - at[index[t]]).length() * 0.5
	return out
