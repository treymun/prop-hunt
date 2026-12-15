class_name ZombieMoves
extends Resource
## The zombies' clips (1.33.0): how the undead of the new maps walk, run, tear planks off a window, climb in, swipe and die. Made
## with Tripo (text to motion), fitted onto one of the zombie models and baked outside the repo into a JSON file;
## tools/zombie_moves.gd turns that into assets/zombies/moves.res. Each frame holds, for the 17 bones the people have, the
## bone's orientation in the model's own space, and where the hips are in hip heights over the ankles (loops walk on the spot).
## A body turns a clip bone into its own with one fixed turn per bone (`model_k`): the bone points where the clip's points.

const BONES := 17
const FILE := "res://assets/zombies/moves.res"

@export var fps := 30.0
@export var names := PackedStringArray()
@export var loops := PackedByteArray()
@export var frames := PackedInt32Array()
@export var ground := PackedFloat32Array() ## loops: hip heights a second the planted foot goes back (the speed with no slide)
@export var travel := PackedVector3Array() ## one-shots: how far the hips go over the clip, in hip heights (model axes)
@export var rot: Array[PackedFloat32Array] = [] ## per clip: frames x BONES x (x, y, z, w)
@export var pos: Array[PackedVector3Array] = [] ## per clip: the hips each frame
@export var model_names := PackedStringArray()
@export var model_k: Array[PackedFloat32Array] = [] ## per model: BONES x (x, y, z, w)

static var _all: ZombieMoves
var _index := {}


static func all() -> ZombieMoves:
	if _all == null:
		_all = load(FILE) as ZombieMoves
		for i in _all.names.size():
			_all._index[_all.names[i]] = i
	return _all


func find(clip: String) -> int:
	return int(_index.get(clip, -1))


func length(c: int) -> float:
	return float(frames[c] - (0 if loops[c] else 1)) / fps


## The fixed turns of one model's bones.
func turns_of(model: String) -> Array[Quaternion]:
	var out: Array[Quaternion] = []
	var m := model_names.find(model)
	var k: PackedFloat32Array = model_k[m] if m >= 0 else PackedFloat32Array()
	for i in BONES:
		out.append(Quaternion(k[i * 4], k[i * 4 + 1], k[i * 4 + 2], k[i * 4 + 3]) if m >= 0 else Quaternion.IDENTITY)
	return out


## Clip `c` at `t` seconds (loops wrap, one-shots hold their last frame) into `q` (BONES orientations); returns the hips.
func sample(c: int, t: float, q: Array[Quaternion]) -> Vector3:
	var n := frames[c]
	var f := t * fps
	var a: int
	var b: int
	var w: float
	if loops[c]:
		f = fposmod(f, float(n))
		a = int(f) % n
		b = (a + 1) % n
		w = f - floorf(f)
	else:
		f = clampf(f, 0.0, float(n - 1))
		a = mini(int(f), n - 1)
		b = mini(a + 1, n - 1)
		w = f - float(a)
	var r := rot[c]
	var ia := a * BONES * 4
	var ib := b * BONES * 4
	for i in BONES:
		var qa := Quaternion(r[ia], r[ia + 1], r[ia + 2], r[ia + 3])
		var qb := Quaternion(r[ib], r[ib + 1], r[ib + 2], r[ib + 3])
		q[i] = qa.slerp(qb, w) if w > 0.001 else qa
		ia += 4
		ib += 4
	return pos[c][a].lerp(pos[c][b], w)
