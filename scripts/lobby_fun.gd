class_name LobbyFun
extends Node
## The lobby's fun while friends join (1.32.0): while friends join, everybody can fire a harmless test shot (the shoot key) at the map,
## ring its bells and singing fish, and play their favourite taunt (the taunt key). Nothing here hurts, scores or is
## kept: the shots are only seen and heard. Every screen draws them (a shot is passed on by the server).

const SHOT_AGAIN := 180 # ms between one's test shots
const TAUNT_AGAIN := 2500 # ms between one's taunts
const REACH := 60.0

var game: Node
var _shot_ms := 0
var _taunt_ms := 0
var _said := false


func on() -> bool:
	return game != null and game.phase == PH.Phase.LOBBY and game.local_player() != null and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED \
		and not game.input_blocked()


func _unhandled_input(event: InputEvent) -> void:
	if not on():
		return
	var me: Node = game.local_player()
	var now := Time.get_ticks_msec()
	if event.is_action_pressed("shoot") and now >= _shot_ms:
		_shot_ms = now + SHOT_AGAIN
		var cam := get_viewport().get_camera_3d()
		if cam == null:
			return
		var from := cam.global_position
		var to := from - cam.global_basis.z * REACH
		var q := PhysicsRayQueryParameters3D.create(from, to, PH.LAYER_WORLD | PH.LAYER_SHOTS)
		q.exclude = [me.get_rid()]
		var hit := get_viewport().get_world_3d().direct_space_state.intersect_ray(q)
		var end: Vector3 = to if hit.is_empty() else hit["position"]
		var normal: Vector3 = Vector3.UP if hit.is_empty() else hit["normal"]
		var kind := "" if hit.is_empty() else MapBuilder.surface_kind(game.map_id, hit["collider"], end)
		_pop.rpc(me.global_position + Vector3.UP * 1.5, end, normal, kind)
		if not _said:
			_said = true
			print("[PH] %s: warm-up shot" % Net.local_name)
	elif event.is_action_pressed("taunt") and now >= _taunt_ms:
		_taunt_ms = now + TAUNT_AGAIN
		var t := Progress.taunt_in(Progress.pack())
		var i := t if t >= 0 else randi() % PH.TAUNT_ALL
		_hoot.rpc(me.global_position + Vector3.UP, i)


## Everybody: a test shot from `from` to `to`: its pop, its mark, the toys it rings. No damage anywhere.
@rpc("any_peer", "call_local", "unreliable_ordered")
func _pop(from: Vector3, to: Vector3, normal: Vector3, kind: String) -> void:
	if game == null or game.phase != PH.Phase.LOBBY or DisplayServer.get_name() == "headless":
		return
	if from.distance_to(to) > REACH + 3.0:
		return
	Sfx.play_at(game, "pistol", from, -10.0, 6.0)
	MapSounds.shot(game, from, to)
	if kind != "":
		GunFx.impact(game, to, normal, kind, true)


@rpc("any_peer", "call_local", "reliable")
func _hoot(at: Vector3, i: int) -> void:
	if game == null or game.phase != PH.Phase.LOBBY or DisplayServer.get_name() == "headless":
		return
	Sfx.play_at(game, "taunt%d" % clampi(i, 0, PH.TAUNT_ALL - 1), at, -2.0, 10.0)
