class_name NavBook
extends RefCounted
## Where people can walk on each map (1.30.0): made once by tools/nav_bake.gd and kept in assets/nav/. Bots and zombies find
## their way with it and the shooter modes start players on its spots.

static var _kept := {}


static func path(map_id: int) -> String:
	return "res://assets/nav/map%d.res" % map_id


## The player's capsule, radius 0.4 (a fatter one seals the 0.8-1.0 m gaps people walk through), on whole cells so the
## bake does not round it.
static func settings() -> NavigationMesh:
	var nm := NavigationMesh.new()
	nm.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	nm.geometry_collision_mask = PH.LAYER_WORLD
	nm.cell_size = 0.2
	nm.cell_height = 0.1
	nm.agent_radius = 0.4
	nm.agent_height = 1.7
	nm.agent_max_climb = 0.4
	nm.agent_max_slope = 46.0
	nm.region_min_size = 4.0
	return nm


## A number that changes when anything solid on the map does.
static func finger(src: NavigationMeshSourceGeometryData3D) -> int:
	var v := src.get_vertices()
	var sum := 0.0
	for i in v.size():
		sum += v[i] * float(i % 97 + 1)
	return hash([v.size(), src.get_indices().size(), roundi(sum)])


static func load_mesh(map_id: int) -> NavigationMesh:
	if not _kept.has(map_id):
		_kept[map_id] = load(path(map_id)) as NavigationMesh if ResourceLoader.exists(path(map_id)) else null
	return _kept[map_id]


## Places to start at: feet + 1 m, like the map's own spawn spots.
static func spots(map_id: int) -> PackedVector3Array:
	var nm := load_mesh(map_id)
	return nm.get_meta("spots", PackedVector3Array()) if nm != null else PackedVector3Array()


## Put the map's walking floor into the world (once for each built map).
static func lay(map: Node3D, map_id: int) -> NavigationRegion3D:
	var there := map.get_node_or_null("Nav") as NavigationRegion3D
	if there != null:
		return there
	var nm := load_mesh(map_id)
	if nm == null:
		return null
	var r := NavigationRegion3D.new()
	r.name = "Nav"
	r.navigation_mesh = nm
	map.add_child(r)
	return r
