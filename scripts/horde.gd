class_name Horde
extends Node3D
## Zombies (stub until it is written)

const SYNCED := []

var fight: Firefight
var wave := 0


func begin() -> void:
	pass


func stop() -> void:
	pass


func tick(_delta: float) -> void:
	pass


func result() -> String:
	return ""


func stats(s: Array) -> Array:
	return s


func knocked(_p: Node) -> void:
	pass


func use_pressed(_p: Node) -> void:
	pass


func rewind(_ms: int) -> void:
	pass


func ray(_from: Vector3, _dir: Vector3, _best: float) -> Array:
	return []


func tall(_id: int) -> float:
	return 1.78


func hurt(_id: int, _by: Node, _dmg: int, _head: bool, _at: Vector3, _dir: Vector3, _power: float, _gun: int) -> void:
	pass


func bashed(_p: Node, _eye: Vector3, _way: Vector3) -> void:
	pass


func blast(_pos: Vector3, _by: Node) -> void:
	pass


func prompt(_me: Node) -> Array:
	return []


func bot(_b: FightBrain, _delta: float) -> void:
	pass


func signs(_me: Node) -> Array:
	return []


func draw_top(_h: FightHud, _me: Node) -> void:
	pass
