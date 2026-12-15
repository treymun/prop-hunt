class_name Pings
extends Node3D
## Team pings (1.32.0): the "ping" key (middle mouse) marks the spot one looks at for one's own team only, with a short line
## that fits what is there: "Enemy spotted!" on a foe, "Push A!" by a bomb site, "Need revive!" when down in Zombies,
## "Check here!" for hunters... The mark hangs in the world for a few seconds, seen through walls by the team. The server
## passes it on to the team; nobody else ever hears of it, so a prop's ping can't give the prop away.

const LIFE := 6.0 # s a mark stays
const AGAIN := 1500 # ms between one player's pings
const REACH := 70.0 # m

var game: Node
var _next_ms := 0
var _sent := {} # server: peer -> ms of their last ping


## Owner: the key was pressed.
func ask(me: Node) -> void:
	var now := Time.get_ticks_msec()
	if now < _next_ms or me == null or game.phase == PH.Phase.LOBBY or game.phase == PH.Phase.MATCH_OVER:
		return
	if not me.alive or (me.team == PH.Team.HUNTER and game.phase == PH.Phase.HIDING and not game.gunning()):
		return
	_next_ms = now + AGAIN
	var from: Vector3 = me.camera.global_position
	var fwd: Vector3 = -me.camera.global_basis.z
	var q := PhysicsRayQueryParameters3D.create(from, from + fwd * REACH, PH.LAYER_WORLD | PH.LAYER_PLAYERS)
	q.exclude = [me.get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	var at: Vector3 = from + fwd * 12.0 if hit.is_empty() else hit["position"]
	_tell.rpc_id(1, at + Vector3.UP * 0.25, _line(me, hit))


## What the mark says.
func _line(me: Node, hit: Dictionary) -> String:
	var f: Node = game.fight if game.gunning() else null
	if f != null and f.mode == PH.Mode.ZOMBIES:
		if me.down:
			return "Need revive!"
		var p: Array = f.horde.shop.prompt(me)
		if p.size() > 1 and str(p[1]) != "":
			return str(p[1]).split("\n")[0]
		return "Over here!"
	if f != null and not hit.is_empty():
		var who: Object = hit["collider"]
		if who is Node and (who as Node).has_method("current_form") and who != me and f.foes(me, who):
			return "Enemy spotted!"
	if f != null and f.mode == PH.Mode.BOMB:
		var at: Vector3 = hit["position"] if not hit.is_empty() else me.global_position
		var z: int = f.bomb.zone_at(at)
		if z >= 0:
			return ("Push %s!" if me.side == f.bomb.attack else "Hold %s!") % f.bomb.title(z)
	if f != null and f.mode == PH.Mode.ROOM and not hit.is_empty() and RoomFight.inside(game.map_id, f.room.spot, hit["position"]):
		return "Take the room!"
	if f == null:
		return "Check here!" if me.team == PH.Team.HUNTER else "Over here!"
	return "Over here!"


## Server: pass it on to the sender's own team.
@rpc("any_peer", "call_local", "reliable")
func _tell(at: Vector3, line: String) -> void:
	if not multiplayer.is_server():
		return
	var id := multiplayer.get_remote_sender_id()
	if id == 0:
		id = 1
	var me: Node = game.get_player(id)
	var now := Time.get_ticks_msec()
	if me == null or now - int(_sent.get(id, -AGAIN)) < AGAIN - 100 or (not me.alive and not me.down):
		return
	_sent[id] = now
	line = line.left(40)
	print("[PH] ping: %s \"%s\"" % [me.display_name, line])
	for q in game.all_players():
		var mate: bool = q.team == me.team if not game.gunning() else (q == me if game.fight.mode == PH.Mode.FFA else not game.fight.foes(me, q))
		if mate:
			if BotLauncher.is_bot_name(q.display_name):
				continue
			_show.rpc_id(q.peer_id, at, line, str(me.display_name))


## The team: show it.
@rpc("authority", "call_local", "reliable")
func _show(at: Vector3, line: String, who: String) -> void:
	Sfx.play_ui(self, "ping", -4.0)
	if DisplayServer.get_name() == "headless":
		return
	var mark := Node3D.new()
	mark.name = "Ping"
	mark.top_level = true
	add_child(mark)
	mark.global_position = at
	var l := Label3D.new()
	l.text = "%s\n%s" % [line, who]
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.fixed_size = true
	l.no_depth_test = true
	l.pixel_size = 0.0009
	l.font_size = 30
	l.outline_size = 10
	l.modulate = Color(1.0, 0.82, 0.25)
	l.outline_modulate = Color(0.12, 0.09, 0.05, 0.9)
	l.position = Vector3.UP * 0.35
	l.render_priority = 10
	mark.add_child(l)
	var dot := Label3D.new() # the arrow on the spot itself
	dot.text = "▼"
	dot.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	dot.fixed_size = true
	dot.no_depth_test = true
	dot.pixel_size = 0.0009
	dot.font_size = 34
	dot.outline_size = 10
	dot.modulate = Color(1.0, 0.82, 0.25)
	dot.outline_modulate = Color(0.12, 0.09, 0.05, 0.9)
	dot.render_priority = 10
	mark.add_child(dot)
	var tw := mark.create_tween()
	tw.tween_interval(LIFE - 1.0)
	tw.tween_property(l, "modulate:a", 0.0, 1.0)
	tw.parallel().tween_property(dot, "modulate:a", 0.0, 1.0)
	tw.parallel().tween_property(l, "outline_modulate:a", 0.0, 1.0)
	tw.parallel().tween_property(dot, "outline_modulate:a", 0.0, 1.0)
	tw.tween_callback(mark.queue_free)
