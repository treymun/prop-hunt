class_name HordeGloom
extends Node
## The power is failing: what makes a map darker while the zombies are played (1.30.0). The same on every quality level: the whole
## picture is exposed less and loses some colour, torches and muzzle flashes cut through it, some lamps stutter. When a wave
## begins and when something screams the lamps around it go mad for a moment (MapRooms does that for ghosts already).

const DARK := [0.52, 0.46, 0.42, 0.46, 0.80, 0.46] # exposure, by map (the playground has only its lanterns)
const DAY := 0.66 # (somebody plays them by day)
const COLOUR := 0.80
const TORCH := 1.4
const STUTTER := 5 # one lamp in so many
const LAMP_MOST := 0.95 # no lamp of a small room is stronger than this (the warehouse has some three times as strong, in white corridors)...
const LAMP_SMALL := 10.0 # ...m it reaches

var k := 0.0 # 0 = the map's own light, 1 = the gloom
var _env: Environment
var _base := Vector3.ONE # exposure, saturation, ambient light
var _made := -1.0 # the exposure we set last
var _map: Node
var _lamps: Array = [] # [lamp, its strength, own number, what is left of it, does it stutter]
var _t := 0.0
var _look_t := 0.0
var _power_k := -1.0 # (1.33.0) the maps made for it: 0 = backup lighting, 1 = the power is on
var _tint_k := 0.0 # ...and the special round's light
var _amb_base := Color.WHITE
var _fog_base := Color.WHITE
var _fog_d := 0.0 # (1.33.0) the map's own fog
var _fog_on := false


func step(delta: float, game: Node, on: bool) -> void:
	if not on and k <= 0.0:
		return
	if game._map != _map:
		if not on: # the map it darkened is gone, and its light with it (the next one may be half built)
			_drop(game)
			return
		_take(game._map)
	_t += delta
	k = move_toward(k, 1.0 if on else 0.0, delta / (1.6 if on else 0.4))
	if _env == null: # (a map that has no sky yet: look again)
		_look_t -= delta
		if _look_t <= 0.0:
			_look_t = 0.5
			_map = null
		return
	if not is_equal_approx(_env.tonemap_exposure, _made): # (the weather changed: the map has set its own values again)
		_base = Vector3(_env.tonemap_exposure, _base.y if _made >= 0.0 else _env.adjustment_saturation, _env.ambient_light_energy)
	var s := smoothstep(0.0, 1.0, k)
	if on and k < 1.0: # they go out in fits and starts
		s = clampf(s + 0.35 * sin(_t * 31.0) * sin(_t * 13.0) * (1.0 - k), 0.0, 1.0)
	var dark := float(DARK[clampi(game.map_id, 0, DARK.size() - 1)]) if game.night else DAY
	var hz: Horde = game.fight.horde if game.fight != null else null
	if game.map_id >= DARK.size() and hz != null: # (1.33.0) built for it, and dark enough by itself: backup lighting until the power is on
		var want := float(hz.shop.power)
		if _power_k < 0.0:
			_power_k = want
		_power_k = move_toward(_power_k, want, delta / 2.5)
		var flick := 0.0 if _power_k <= 0.0 or _power_k >= 1.0 else 0.3 * sin(_t * 41.0) * sin(_t * 17.0)
		dark = lerpf(0.62, 0.9, clampf(_power_k + flick, 0.0, 1.0))
		_tint_k = move_toward(_tint_k, 1.0 if hz.frenzy and hz.rest == 0 else 0.0, delta / 2.0)
		var tint: Color = HordePlan.kit(game.map_id).get("special_light", Color.WHITE)
		_env.ambient_light_color = _amb_base.lerp(tint, 0.6 * _tint_k)
		var thick := float(HordePlan.kit(game.map_id).get("special_fog", 0.0)) # (Harbor) the siren fog rolls in thick
		if thick > 0.0:
			_env.fog_enabled = _fog_on or _tint_k > 0.0
			_env.fog_density = lerpf(_fog_d, thick, _tint_k)
		if _env.fog_enabled:
			_env.fog_light_color = _fog_base.lerp(tint, 0.6 * _tint_k)
	_made = _base.x * lerpf(1.0, dark, s)
	_env.tonemap_exposure = _made
	_env.adjustment_saturation = lerpf(_base.y, _base.y * COLOUR, s)
	_env.ambient_light_energy = lerpf(_base.z, _base.z * 0.8, s)
	for l: Array in _lamps:
		if not is_instance_valid(l[0]):
			continue
		var rest := lerpf(1.0, l[3], s)
		if not l[4]:
			(l[0] as Light3D).light_energy = float(l[1]) * rest
			continue
		var n: float = l[2]
		var f := sin(_t * 1.7 + n) + sin(_t * 0.61 + n * 3.1) # (its mood)
		var dip := 1.0
		if f > 0.9:
			var q := sin(_t * 37.0 + n) * sin(_t * 23.0 + n * 2.0)
			dip = 0.12 if q > 0.15 else 0.8
		(l[0] as Light3D).light_energy = float(l[1]) * rest * lerpf(1.0, dip, s)
	if Net.args.has("gloom-trace") and Engine.get_process_frames() % 60 == 0:
		print("[PH] gloom: map %d, on %s, k %.2f, base %s, made %.3f, env now %.3f, night %s" % [game.map_id, on, k, _base, _made, _env.tonemap_exposure, game.night])
	_look_t -= delta
	if _look_t <= 0.0 and on:
		_look_t = 0.5
		for p in game.all_players():
			_shade(p, true)
	for p in game.all_players():
		if p.flashlight != null:
			p.flashlight.light_energy = PH.FLASHLIGHT_ENERGY * lerpf(1.0, TORCH, s)
	if not on and k <= 0.0:
		_env.tonemap_exposure = _base.x
		_env.adjustment_saturation = _base.y
		_env.ambient_light_energy = _base.z
		_env.ambient_light_color = _amb_base
		_env.fog_light_color = _fog_base
		if float(HordePlan.kit(game.map_id).get("special_fog", 0.0)) > 0.0:
			_env.fog_density = _fog_d
			_env.fog_enabled = _fog_on
		_drop(game)


func _drop(game: Node) -> void:
	for p in game.all_players():
		_shade(p, false)
		if p.flashlight != null:
			p.flashlight.light_energy = PH.FLASHLIGHT_ENERGY
	k = 0.0
	_map = null
	_env = null
	_made = -1.0
	_lamps.clear()


## Whoever moves near a lamp has its shadows drawn anew, and with four people and a crowd in one room that was every lamp in every
## picture: 26 of them a second instead of 60. While the zombies are played nobody throws a shadow; a soft dark patch on the floor
## says where they stand, on every quality level.
static func patch() -> Decal:
	if _soft == null:
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
		g.colors = PackedColorArray([Color(0, 0, 0, 1), Color(0, 0, 0, 0.72), Color(0, 0, 0, 0)])
		_soft = GradientTexture2D.new()
		_soft.gradient = g
		_soft.fill = GradientTexture2D.FILL_RADIAL
		_soft.fill_from = Vector2(0.5, 0.5)
		_soft.fill_to = Vector2(0.5, 0.0)
		_soft.width = 64
		_soft.height = 64
	var d := Decal.new()
	d.name = "Patch"
	d.texture_albedo = _soft
	d.size = Vector3(1.15, 0.7, 1.15)
	d.modulate = Color(0, 0, 0, 0.62)
	d.cull_mask = MapLight.DECALS_ON
	d.upper_fade = 0.6
	d.lower_fade = 0.6
	return d


static var _soft: GradientTexture2D


func _shade(p: Node3D, on: bool) -> void:
	var mark := p.get_node_or_null("Patch") as Decal
	if on and mark == null:
		p.add_child(patch())
	elif not on and mark != null:
		mark.queue_free()
	if mark != null:
		mark.visible = p.alive
	for g: GeometryInstance3D in p.find_children("*", "GeometryInstance3D", true, false):
		if on and g.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
			g.set_meta("threw", g.cast_shadow)
			g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		elif not on and g.has_meta("threw"):
			g.cast_shadow = g.get_meta("threw")
			g.remove_meta("threw")


func _take(map: Node) -> void:
	_map = map
	_env = null
	_made = -1.0
	_lamps.clear()
	if map == null:
		return
	for w: WorldEnvironment in map.find_children("*", "WorldEnvironment", true, false):
		_env = w.environment
	if _env != null:
		_amb_base = _env.ambient_light_color
		_fog_base = _env.fog_light_color
		_fog_d = _env.fog_density
		_fog_on = _env.fog_enabled
	_power_k = -1.0
	_tint_k = 0.0
	for l: OmniLight3D in map.find_children("*", "OmniLight3D", true, false):
		var n: int = absi(hash(l.global_position.snapped(Vector3.ONE * 0.1)))
		var left := LAMP_MOST / l.light_energy if l.light_energy > LAMP_MOST and l.omni_range < LAMP_SMALL else 1.0
		if l.visible and (n % STUTTER == 0 or left < 1.0):
			_lamps.append([l, l.light_energy, float(n % 1000) * 0.0063, left, n % STUTTER == 0])
