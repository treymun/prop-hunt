extends SceneTree
# Lists decoys within r of a point: --map=N --at=x,y,z --r=R
func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else ""
	var v := str(args.get("at", "0,0,0")).split(",")
	var at := Vector3(float(v[0]), float(v[1]), float(v[2]))
	var r := float(args.get("r", "1.0"))
	var holder := Node3D.new()
	get_root().add_child(holder)
	var map := MapBuilder.build(holder, int(args.get("map", "0")))
	for i in 3:
		await physics_frame
	for n in map.get_children():
		if n.is_in_group("decoy") and (n as Node3D).position.distance_to(at) < r:
			print("DECOY %s %s yaw %.0f" % [PropLibrary.prop_name(int(n.get_meta("prop_id"))), str((n as Node3D).position), (n as Node3D).rotation_degrees.y])
	quit()
