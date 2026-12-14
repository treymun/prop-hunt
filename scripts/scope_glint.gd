class_name ScopeGlint
extends MeshInstance3D
## The scope of the Last Stand rifle flashes when it points at you (1.29.0), next to the heartbeat. Only the hunter it
## points at sees it. The flash is a picture of its own: it needs no light and no glow, so it is the same by day, at
## night and on Low, Medium and High, and never smaller than PIXELS, so a small screen does not hide it.

const LENS := Vector3(0.0, 0.125, -0.24) # on the rifle
const FLASH := 0.55 # s one flash lasts
const AGAIN := 1.5 # s from one to the next while the scope stays on you
const PIXELS := 118.0 # how high the star is at least, on a picture 1080 high
const SHADER := "shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, shadows_disabled, depth_draw_never, depth_test_disabled, fog_disabled;
uniform float power = 0.0;
uniform float least = 0.085; // of the picture's height
void vertex() {
	vec4 at = MODELVIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0);
	float tall = max(0.30, -at.z * least / abs(PROJECTION_MATRIX[1][1]));
	at.xy += VERTEX.xy * tall * (0.55 + 0.45 * power);
	POSITION = PROJECTION_MATRIX * at;
}
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float edge = 1.0 - smoothstep(0.75, 1.0, r);
	float core = exp(-r * r * 60.0);
	float rays = exp(-abs(p.y) * 34.0 - abs(p.x) * 3.0) + 0.8 * exp(-abs(p.x) * 34.0 - abs(p.y) * 3.6);
	vec2 q = vec2(p.x + p.y, p.x - p.y) * 0.7071;
	rays += 0.35 * (exp(-abs(q.y) * 40.0 - abs(q.x) * 7.0) + exp(-abs(q.x) * 40.0 - abs(q.y) * 7.0));
	float halo = exp(-r * r * 9.0) * 0.6;
	float bright = clamp(core * 1.6 + rays, 0.0, 1.0);
	ALBEDO = mix(vec3(0.25, 0.62, 1.0), vec3(1.0), bright) * (1.0 + bright);
	ALPHA = clamp(bright + halo, 0.0, 1.0) * edge * power;
}"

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
	_mat.shader = Fx.shader("scope_glint", SHADER)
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
	var from: Vector3 = sniper.global_position + Vector3.UP * (1.05 if sniper.crouching else 1.55)
	var to: Vector3 = who.global_position + Vector3.UP * (1.0 if who.crouching else 1.45)
	var d := to - from
	if d.length() < 1.0:
		return false
	var way := Basis.from_euler(Vector3(sniper.sync_look.x, sniper.sync_look.y, 0.0)) * Vector3.FORWARD
	if way.angle_to(d) > maxf(deg_to_rad(2.5), atan(1.1 / d.length())):
		return false
	var q := PhysicsRayQueryParameters3D.create(from, to, PH.LAYER_WORLD)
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
	visible = _t < FLASH and sniper.alive
	if not visible:
		return
	var gun: Node3D = sniper.body.gun if sniper.body != null else null
	global_position = gun.global_transform * LENS if gun != null else sniper.global_position + Vector3.UP * 1.5
	var u := _t / FLASH
	_mat.set_shader_parameter("power", smoothstep(0.0, 0.16, u) * (1.0 - smoothstep(0.4, 1.0, u)))
