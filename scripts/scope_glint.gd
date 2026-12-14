class_name ScopeGlint
extends MeshInstance3D
## The scope of the Last Stand rifle flashes when it points at you (1.29.0), next to the heartbeat. Only the hunter it
## points at sees it. The flash is a picture of its own: it needs no light and no glow, so it is the same by day, at
## night and on Low, Medium and High, and never smaller than PIXELS, so a small screen does not hide it.

const LENS := Vector3(0.0, 0.125, -0.24) # on the rifle
const FLASH := 0.55 # s one flash lasts
const AGAIN := 1.5 # s from one to the next while the scope stays on you
const PIXELS := 118.0 # how high the star is at least, on a picture 1080 high

var game: Node
var flashes := 0 # this round
var _t := 10.0
var _mat: ShaderMaterial


func _init(g: Node = null) -> void:
	name = "ScopeGlint"
	game = g
	mesh = QuadMesh.new()
	(mesh as QuadMesh).size = Vector2(1, 1)
	_mat = ShaderMaterial.new()
	_mat.shader = Fx.shader("scope_glint", Fx.GLINT_SHADER)
	_mat.set_shader_parameter("least", 2.0 * PIXELS / 1080.0)
	_mat.render_priority = 10
	material_override = _mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	extra_cull_margin = 4.0
	visible = false


## The scope of `sniper` points at `who`, and nothing stands between: what the flash shows (bots go by it too).
static func points_at(sniper: Node, who: Node) -> bool:
	if sniper == null or not sniper.alive or not sniper.armed or not sniper.zoomed or who == null or not who.alive:
		return false
	var d := _eye_of(who) - _eye_of(sniper)
	if d.length() < 1.0:
		return false
	var way := Basis.from_euler(Vector3(sniper.sync_look.x, sniper.sync_look.y, 0.0)) * Vector3.FORWARD
	if way.angle_to(d) > maxf(deg_to_rad(2.5), atan(1.1 / d.length())):
		return false
	return _clear(sniper, who)


static func _eye_of(p: Node) -> Vector3:
	return p.global_position + Vector3.UP * (1.05 if p.crouching else 1.5)


static func _clear(sniper: Node, who: Node) -> bool:
	var q := PhysicsRayQueryParameters3D.create(_eye_of(sniper), _eye_of(who), PH.LAYER_WORLD)
	return sniper.get_world_3d().direct_space_state.intersect_ray(q).is_empty()


func _process(delta: float) -> void:
	_t += delta
	var sniper: Node = game.duel.sniper()
	if sniper == null:
		visible = false
		return
	var me: Node = game.local_player()
	if _t >= AGAIN and me != null and me.team == PH.Team.HUNTER and not game.duel.holding() and points_at(sniper, me):
		_t = 0.0
		flashes += 1
		print("[PH] %s: the scope glints at me (%d m)" % [Net.local_name, roundi(me.global_position.distance_to(sniper.global_position))])
	visible = _t < FLASH and sniper.alive and me != null and _clear(sniper, me) # (gone when somebody steps in between)
	if not visible:
		return
	var gun: Node3D = sniper.body.gun if sniper.body != null else null
	global_position = gun.global_transform * LENS if gun != null else sniper.global_position + Vector3.UP * 1.5
	var u := _t / FLASH
	_mat.set_shader_parameter("power", smoothstep(0.0, 0.16, u) * (1.0 - smoothstep(0.4, 1.0, u)))
