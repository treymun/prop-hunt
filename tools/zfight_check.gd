extends SceneTree
## Z-fighting audit (1.19.1): builds each map and lists same-facing, (near-)coplanar, overlapping
## axis-aligned faces that a player could see (a point 3 cm in front of the overlap is not inside
## a wall or block). MapBuilder's z-fighting guard (MapDetail.ZGuard) should leave only tiny
## overlaps inside some prop models and shelf stock.
## godot --headless --path . -s tools/zfight_check.gd [-- MAP] [props]   (MAP -1: props only)
const EPS := 0.00105 # plane distance that counts as a fight (the guard leaves 1.2 mm)
const MIN_AREA := 0.0004 # m2 of overlap
const CELL := 2.0

var tris := [] # [axis, sign, d, PackedVector2Array, owner, kind, centroid]

func _initialize() -> void:
	_run.call_deferred()

func _owner(n: Node, map: Node) -> String:
	var path := []
	var p := n
	while p != null and p != map:
		if p.is_in_group("decoy") or p.has_meta("prop_id"):
			return "PROP:" + PropLibrary.prop_name(int(p.get_meta("prop_id", -1))) if p.has_meta("prop_id") else "PROP"
		path.push_front(String(p.name))
		p = p.get_parent()
	if path.size() > 2:
		path = [path[0], path[1]]
	return "/".join(path)

func _add_mesh(mesh: Mesh, xf: Transform3D, owner: String, skip_props: bool, gi: GeometryInstance3D = null) -> void:
	if mesh == null:
		return
	if skip_props and owner.begins_with("PROP"):
		return
	for si in mesh.get_surface_count():
		var arr := mesh.surface_get_arrays(si)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
		var mat: Material = (gi as MeshInstance3D).get_active_material(si) if gi is MeshInstance3D else (gi.material_override if gi and gi.material_override else mesh.surface_get_material(si))
		var kind := "none"
		if mat:
			kind = mat.resource_name if mat.resource_name != "" else mat.get_class()
			if mat is BaseMaterial3D:
				kind += " " + (mat as BaseMaterial3D).albedo_color.to_html(false)
		var nrm = arr[Mesh.ARRAY_NORMAL]
		var nb := xf.basis.inverse().transposed()
		var n := idx.size() if idx.size() > 0 else v.size()
		var t := 0
		while t + 2 < n:
			var a := xf * v[idx[t] if idx.size() > 0 else t]
			var b := xf * v[idx[t + 1] if idx.size() > 0 else t + 1]
			var c := xf * v[idx[t + 2] if idx.size() > 0 else t + 2]
			t += 3
			var nn := (b - a).cross(c - a)
			var l := nn.length()
			if l < 1e-7:
				continue
			nn /= l
			# Godot front faces wind clockwise: take the facing from the vertex normal when there is one
			if nrm != null and (nrm as PackedVector3Array).size() > 0:
				var vn: Vector3 = nb * (nrm as PackedVector3Array)[idx[t - 3] if idx.size() > 0 else t - 3]
				if vn.dot(nn) < 0.0:
					nn = -nn
			else:
				nn = -nn
			var axis := -1
			for k in 3:
				if absf(nn[k]) > 0.9995:
					axis = k
			if axis < 0:
				continue
			var u := (axis + 1) % 3
			var w := (axis + 2) % 3
			var poly := PackedVector2Array([Vector2(a[u], a[w]), Vector2(b[u], b[w]), Vector2(c[u], c[w])])
			tris.append([axis, 1 if nn[axis] > 0 else -1, (a[axis] + b[axis] + c[axis]) / 3.0, poly, owner, kind, (a + b + c) / 3.0])

func _collect(node: Node, map: Node, skip_props: bool) -> void:
	if node is MeshInstance3D and (node as MeshInstance3D).visible:
		var mi := node as MeshInstance3D
		var lab := _owner(mi, map)
		if not lab.begins_with("PROP"):
			var par := mi.get_parent()
			var cat := "batch:" + String(par.name) if par != map and not (par is StaticBody3D) and not String(par.name).begins_with("@") else ("body" if par is StaticBody3D else "vis")
			var sz := mi.mesh.get_aabb().size if mi.mesh else Vector3.ZERO
			var mn := sz[sz.min_axis_index()]
			lab = cat + ("(thin %.3f)" % mn if mn < 0.06 and cat != "batch:" + String(par.name) else "")
		_add_mesh(mi.mesh, mi.global_transform, lab, skip_props, mi)
	elif node is MultiMeshInstance3D and node.visible:
		var mm := (node as MultiMeshInstance3D).multimesh
		if mm:
			var own := _owner(node, map) + ":" + String(node.name)
			for i in mm.instance_count:
				_add_mesh(mm.mesh, node.global_transform * mm.get_instance_transform(i), own + "[mm]", skip_props, node)
	for ch in node.get_children():
		_collect(ch, map, skip_props)

func _area(p: PackedVector2Array) -> float:
	var s := 0.0
	for i in p.size():
		s += p[i].cross(p[(i + 1) % p.size()])
	return absf(s) * 0.5

func _bbox(p: PackedVector2Array) -> Rect2:
	var r := Rect2(p[0], Vector2.ZERO)
	for q in p:
		r = r.expand(q)
	return r

var space: PhysicsDirectSpaceState3D = null

func _find(label: String, m: int) -> Array:
	var buckets := {}
	for i in tris.size():
		var t: Array = tris[i]
		var key := "%d|%d|%d" % [t[0], t[1], int(floor(float(t[2]) / (EPS * 2.0)))]
		if not buckets.has(key):
			buckets[key] = []
		buckets[key].append(i)
	var groups := {}
	var seen := {}
	for key in buckets:
		var parts: PackedStringArray = key.split("|")
		var cand: Array = []
		for dk in [0, 1]:
			var k2 := "%s|%s|%d" % [parts[0], parts[1], int(parts[2]) + dk]
			if buckets.has(k2):
				cand.append_array(buckets[k2])
		var mine: Array = buckets[key]
		# grid within this plane neighbourhood
		var grid := {}
		for j in cand:
			var r := _bbox(tris[j][3])
			for gx in range(int(floor(r.position.x / CELL)), int(floor(r.end.x / CELL)) + 1):
				for gy in range(int(floor(r.position.y / CELL)), int(floor(r.end.y / CELL)) + 1):
					var gk := Vector2i(gx, gy)
					if not grid.has(gk):
						grid[gk] = []
					grid[gk].append(j)
		for i in mine:
			var ti: Array = tris[i]
			var ri := _bbox(ti[3])
			for gx in range(int(floor(ri.position.x / CELL)), int(floor(ri.end.x / CELL)) + 1):
				for gy in range(int(floor(ri.position.y / CELL)), int(floor(ri.end.y / CELL)) + 1):
					for j in grid.get(Vector2i(gx, gy), []):
						if j == i:
							continue
						var a := mini(i, j)
						var b := maxi(i, j)
						var pk := a * 10000000 + b
						if seen.has(pk):
							continue
						seen[pk] = true
						var tj: Array = tris[j]
						if absf(float(ti[2]) - float(tj[2])) > EPS:
							continue
						var rj := _bbox(tj[3])
						var ov := ri.intersection(rj)
						if ov.get_area() < MIN_AREA:
							continue
						var tot := 0.0
						for poly in Geometry2D.intersect_polygons(ti[3], tj[3]):
							tot += _area(poly)
						if tot < MIN_AREA:
							continue
						if space != null:
							var c2 := Vector2.ZERO
							var polys := Geometry2D.intersect_polygons(ti[3], tj[3])
							var pp: PackedVector2Array = polys[0]
							for q in pp:
								c2 += q
							c2 /= pp.size()
							var p3 := Vector3.ZERO
							var ax: int = ti[0]
							p3[ax] = float(ti[2]) + 0.03 * int(ti[1])
							p3[(ax + 1) % 3] = c2.x
							p3[(ax + 2) % 3] = c2.y
							var pq := PhysicsPointQueryParameters3D.new()
							pq.position = p3
							pq.collision_mask = PH.LAYER_WORLD
							var hidden := false
							for h in space.intersect_point(pq, 8):
								if not (h["collider"] as Node).is_in_group("decoy"):
									hidden = true
							if hidden:
								continue
							if p3.y < -0.01:
								continue
						var o1 := "%s{%s}" % [ti[4], ti[5]]
						var o2 := "%s{%s}" % [tj[4], tj[5]]
						var gkey := (o1 + "  <>  " + o2) if o1 < o2 else (o2 + "  <>  " + o1)
						if not groups.has(gkey):
							groups[gkey] = [0, 0.0, ti[6], absf(float(ti[2]) - float(tj[2]))]
						groups[gkey][0] += 1
						groups[gkey][1] += tot
	var out := []
	for g in groups:
		out.append([groups[g][1], groups[g][0], g, groups[g][2], groups[g][3]])
	out.sort_custom(func(x, y): return x[0] > y[0])
	print("##### %s: %d triangles, %d fighting pairs groups" % [label, tris.size(), out.size()])
	for e in out:
		var room := MapBuilder.room_at(m, e[3]) if m >= 0 else ""
		print("  %.3f m2  x%d  gap %.4f  @(%.1f,%.2f,%.1f) [%s]  %s" % [e[0], e[1], e[4], e[3].x, e[3].y, e[3].z, room, e[2]])
	return out

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var maps: Array = range(MapBuilder.count())
	if args.size() > 0 and args[0].is_valid_int():
		maps = [int(args[0])] if int(args[0]) >= 0 else []
	var total := 0.0
	for m: int in maps:
		var holder := Node3D.new()
		get_root().add_child(holder)
		var map := MapBuilder.build(holder, m)
		for i in 3:
			await physics_frame
		space = get_root().get_world_3d().direct_space_state
		tris.clear()
		_collect(map, map, true)
		for e: Array in _find(MapBuilder.map_name(m), m):
			total += float(e[0])
		holder.queue_free()
		await process_frame
	if not maps.is_empty():
		print("z-fight check: %.2f m2 of visible fighting faces on %d map(s)" % [total, maps.size()])
	if args.has("props"):
		for id in PropLibrary.count():
			tris.clear()
			var holder2 := Node3D.new()
			get_root().add_child(holder2)
			var v := PropLibrary.make_visual(id)
			holder2.add_child(v)
			_collect(v, holder2, false)
			space = null
			var res := _find("prop " + PropLibrary.prop_name(id), -1)
			holder2.queue_free()
	quit()
