extends SceneTree
func _initialize() -> void:
	var hp: Array = []
	for id in PropLibrary.count():
		hp.append(PH.prop_max_health(id))
	hp.sort()
	var n := hp.size()
	print("props %d  min %d  p10 %d  p25 %d  median %d  p75 %d  p90 %d  max %d" % [n, hp[0], hp[n/10], hp[n/4], hp[n/2], hp[n*3/4], hp[n*9/10], hp[n-1]])
	var at40 := 0
	for h in hp:
		if h <= 45: at40 += 1
	print("props at 45 hp or less: %d" % at40)
	quit()
