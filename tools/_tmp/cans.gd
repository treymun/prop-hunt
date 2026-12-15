extends SceneTree
func walk(v, id: int, k: String) -> void:
	if v is Array:
		if v.size() > 1 and v[0] is int and v[0] == can and v[1] is Vector3: print(id, " ", k, " ", v)
		else:
			for e in v: walk(e, id, k)
var can := 0
func _init() -> void:
	can = load("res://scripts/props.gd").id_of("Can Stack")
	for id in 6:
		var d: Dictionary = load("res://scripts/map.gd")._def(id)
		for k in d: walk(d[k], id, str(k))
	quit()
