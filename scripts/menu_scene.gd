class_name MenuScene
extends Node3D
## The little scene behind the main menu (1.22.0): a hunter walks up and down the Playground's path,
## and something that looks like a bin follows behind their back. It only moves while nobody is looking,
## stands still the moment the hunter turns round - and once they have gone past, it is a different bin.
## Uses the game's own people and props with their own walks; nothing here runs during a game.

const CENTER := Vector3(0.2, 0.0, -0.9) # on the path, in front of the play hut
const ALONG := Vector3(-1, 0, 0) # screen right
const FROM := Vector3(0.5, 1.4, -6.7) # the camera
const END := 3.7 # how far the hunter walks each way
const WALK := 1.35
const SNEAK := 2.3
const FOLLOW := 1.9 # the prop stays this far behind
const FORMS := ["Trash Can", "Traffic Cone", "Cooler", "Beach Ball", "Garden Gnome", "Potted Plant", "Barrel", "Basketball"]

enum { WALKING, LOOKING, TURNING }

var _cam: Camera3D
var _hunter: HunterBody
var _prop: Node3D
var _anim: PropAnim
var _mark: Label3D
var _forms: Array[int] = []
var _form := 0
var _t := 0.0
var _hx := -1.0
var _dir := 1.0
var _state := WALKING
var _wait := 0.0
var _checked := false # this time past it
var _changed := false
var _yaw := 0.0
var _px := -3.0
var _pv := 0.0
var _burst := 0.0
var _hold := 0.4
var _drift := 0.0


func _ready() -> void:
	_cam = Camera3D.new()
	_cam.fov = 47.0
	_cam.h_offset = -1.35 # the menu card stands on the left, the scene plays to the right of it
	add_child(_cam)
	for n in FORMS:
		var id := PropLibrary.id_of(n)
		if id >= 0:
			_forms.append(id)
	if _forms.is_empty():
		_forms.append(1)
	_forms.shuffle()
	_hunter = PropLibrary.make_hunter_visual(randi() % PropLibrary.HUNTER_MODELS.size(), 0)
	add_child(_hunter)
	_mark = Label3D.new()
	_mark.text = "?"
	_mark.font = UiTheme.marker()
	_mark.font_size = 120
	_mark.outline_size = 30
	_mark.pixel_size = 0.0034
	_mark.modulate = UiTheme.FLUORO
	_mark.outline_modulate = UiTheme.INK
	_mark.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_mark.visible = false
	add_child(_mark)
	_prop = Node3D.new()
	add_child(_prop)
	_yaw = _facing(_dir)
	_become(false)
	_place(0.016)
	_cam.make_current()


## Like the game does when it closes. Every disguise here is also cut into pieces ahead of time (`PropAnim`);
## leaving those until the engine has gone crashed 1.22.0 each time it was closed from the menu.
func _exit_tree() -> void:
	Fx.shutdown()


## Model yaw for walking towards screen right (1) or left (-1).
func _facing(dir: float) -> float:
	var d := ALONG * dir
	return atan2(-d.x, -d.z)


func _become(puff: bool) -> void:
	_form = (_form + 1) % _forms.size()
	var id := _forms[_form]
	if _anim:
		_anim.vanish()
	_anim = PropAnim.new()
	_anim.setup(id, self, randi() % PropLibrary.LABELS)
	_prop.add_child(_anim)
	_prop.rotation.y = randf_range(-0.6, 0.6)
	if puff:
		_anim.pop()
		Fx.morph_puff(self, _prop.global_position, PropLibrary.size(id))


func _process(delta: float) -> void:
	delta = minf(delta, 0.05)
	_t += delta
	var was := _hx
	var look_down := 0.0
	var want := _facing(_dir)
	match _state:
		WALKING:
			_hx += _dir * WALK * delta
			var ahead := (_px - _hx) * _dir
			if not _checked and ahead > 0.0 and ahead < 0.75: # wait a moment...
				_checked = true
				_state = LOOKING
				_wait = 2.3
			elif _hx * _dir >= END:
				_state = TURNING
				_wait = 1.9
		LOOKING:
			_wait -= delta
			want = atan2(-(FROM.x - CENTER.x), -(FROM.z - CENTER.z)) + 0.25 * _dir # down at the prop, in front of them
			look_down = -0.55
			if _wait <= 0.0:
				_state = WALKING
		TURNING:
			_wait -= delta
			want = _facing(_dir) + sin((1.9 - _wait) * 3.2) * 0.7 # a look left, a look right
			if _wait <= 0.0:
				_dir = -_dir
				_state = WALKING
				_checked = false
				_changed = false
	_yaw = lerp_angle(_yaw, want, 1.0 - exp(-delta * 5.0))
	var vel := ALONG * ((_hx - was) / maxf(delta, 0.001))
	_hunter.step(delta, Basis(Vector3.UP, -_yaw) * vel, false, look_down, _yaw, false)

	# The prop: only behind the hunter's back, in short dashes.
	var behind := (_hx - _px) * _dir
	var free := _state == WALKING and behind > 1.1
	if free and _checked and not _changed and behind > 1.5:
		_changed = true
		_hold = 0.75
		_become(true)
	_hold -= delta
	_burst -= delta
	if _hold <= 0.0 and _burst <= 0.0: # next dash
		_burst = randf_range(0.5, 0.95)
		_hold = _burst + randf_range(0.3, 0.6)
	var go := free and _burst > 0.0 and behind > FOLLOW
	_pv = move_toward(_pv, SNEAK if go else 0.0, delta * 12.0)
	if not free:
		_pv = 0.0
	_px += _dir * _pv * delta
	_place(delta)


func _place(delta: float) -> void:
	var toward := (FROM - CENTER) * Vector3(1, 0, 1)
	_hunter.position = CENTER + ALONG * _hx
	_hunter.rotation.y = _yaw
	_prop.position = CENTER + ALONG * _px + toward.normalized() * 0.95
	_anim.step(delta, Basis(Vector3.UP, -_prop.rotation.y) * (ALONG * _dir * _pv), false, 0.0, 0.0)
	_mark.visible = _state == LOOKING and _wait < 1.9 and _wait > 0.35
	_mark.position = _hunter.position + Vector3(0, 2.2 + sin(_t * 6.0) * 0.03, 0)
	_drift = lerpf(_drift, (_hx + _px) * 0.09, 1.0 - exp(-delta * 0.8))
	_cam.position = FROM + ALONG * (_drift + sin(_t * 0.21) * 0.22) + Vector3(0, sin(_t * 0.17) * 0.06, 0)
	_cam.look_at(CENTER + Vector3(0, 0.98, 0) + ALONG * _drift * 1.3, Vector3.UP)
