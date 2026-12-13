class_name Grenade
extends Node3D
## A thrown grenade (1.27.0). Until 1.26.0 it was a physics ball that never bounced, flew through players and
## was still rolling at 5.8 m/s when it went off. Now the server moves it in traced steps against the same fine
## shapes bullets use (HitShape), so it goes under a table and off its leg, bounces off people and props
## alike (a player in disguise and a fake the same way), and rolls out after a few metres.
## The other peers get position and rotation through the synchronizer; the fuse and the blast are game.gd's.

const R := 0.085 # what you see in flight is this big
const BOUNCE := 0.42 # of the speed into a wall or floor that comes back
const GRIP := 0.6 # of the speed along it that is kept in a bounce
const REST := 0.9 # m/s into the floor: slower than this it stops hopping and rolls
const ROLL_DRAG := 7.0 # m/s lost a second while rolling
const MASK := PH.LAYER_WORLD | PH.LAYER_PLAYERS | PH.LAYER_SHOTS

var vel := Vector3.ZERO
var fall := 9.8
var skip: Array[RID] = [] # the thrower
var bounces := 0
var _seen := Vector3.INF # (every peer) for the clink: where it was, how it moved
var _seen_v := Vector3.ZERO
var _clink_ms := 0


func _physics_process(delta: float) -> void:
	if is_multiplayer_authority() and not freed():
		step(delta)
	_clink(delta)


func freed() -> bool:
	return is_queued_for_deletion()


func step(delta: float) -> void:
	var space := get_world_3d().direct_space_state
	var at := global_position
	vel.y -= fall * delta
	var left := delta
	for i in 4:
		var speed := vel.length()
		if speed < 0.01 or left <= 0.0:
			break
		var dir := vel / speed
		var hit := HitShape.cast(space, at, at + dir * (speed * left + R * 1.5), MASK, skip)
		if hit.is_empty():
			at += vel * left
			break
		var n: Vector3 = hit["normal"]
		var to: float = at.distance_to(hit["position"])
		var into := -dir.dot(n)
		if into <= 0.05: # (grazing it: slide past)
			at += vel * left
			break
		var free := maxf(to - R / maxf(into, 0.3), 0.0)
		if free >= speed * left:
			at += vel * left
			break
		at += dir * free
		left -= free / speed
		_bounce(n, n.y > 0.7)
	# Resting on something: keep the ball on top of it and let it roll out.
	var under := HitShape.cast(space, at + Vector3.UP * R, at + Vector3.DOWN * (R + 0.01), MASK, skip)
	if not under.is_empty() and (under["normal"] as Vector3).y > 0.7 and vel.y <= 0.0:
		at.y = maxf(at.y, (under["position"] as Vector3).y + R)
		if vel.y < -REST:
			_bounce(Vector3.UP, true)
		else:
			vel.y = 0.0
			var flat := Vector2(vel.x, vel.z)
			flat = flat.move_toward(Vector2.ZERO, ROLL_DRAG * delta)
			vel.x = flat.x
			vel.z = flat.y
	var turn := Vector3.UP.cross(vel)
	if turn.length() > 0.02:
		global_basis = (Basis(turn.normalized(), minf(vel.length() / R, 22.0) * delta) * global_basis).orthonormalized()
	global_position = at


func _bounce(n: Vector3, floor_like: bool) -> void:
	var into := -vel.dot(n)
	if into <= 0.0:
		return
	var along := vel + n * into
	if floor_like and into < REST:
		vel = along
		return
	vel = along * GRIP + n * into * BOUNCE
	bounces += 1


## Every peer: a clink when the flight bends (no message needed; the copies only get positions).
func _clink(delta: float) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var here := global_position
	if _seen.is_finite() and not here.is_equal_approx(_seen):
		var v := (here - _seen) / maxf(delta, 0.001)
		if _seen_v.length() > 2.0 and (v - _seen_v).length() > 2.6 and Time.get_ticks_msec() - _clink_ms > 130:
			_clink_ms = Time.get_ticks_msec()
			Sfx.play_at(get_parent(), "grenade_bounce", here, clampf(-14.0 + (v - _seen_v).length() * 1.1, -14.0, 0.0), 5.0)
		_seen_v = _seen_v.lerp(v, 0.6) if _seen_v.length() > 0.01 else v
	_seen = here
